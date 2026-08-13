pipeline {
    agent any

    environment {
        CHART_PATH = 'charts/ml-api'
        REGISTRY = 'registry.example.com'
        OCI_REPOSITORY = 'oci://registry.example.com/helm'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Helm Lint') {
            steps {
                sh 'helm lint ${CHART_PATH}'
            }
        }

        stage('Render All Environments') {
            steps {
                sh '''
                    set -e

                    helm template ml-api-dev ${CHART_PATH} -f ${CHART_PATH}/values-dev.yaml --namespace ml-dev > /tmp/dev.yaml

                    helm template ml-api-staging ${CHART_PATH} -f ${CHART_PATH}/values-staging.yaml --namespace ml-staging > /tmp/staging.yaml

                    helm template ml-api-prod ${CHART_PATH} -f ${CHART_PATH}/values-prod.yaml --namespace ml-prod > /tmp/prod.yaml
                '''
            }
        }

        stage('Helm Unit Tests') {
            steps {
                sh '''
                    set -e

                    if ! helm plugin list | grep -q helm-unittest; then
                      helm plugin install https://github.com/helm-unittest/helm-unittest.git
                    fi

                    helm unittest ${CHART_PATH}
                '''
            }
        }

        stage('Package Chart') {
            steps {
                sh '''
                    set -e
                    rm -rf dist
                    mkdir -p dist
                    helm package ${CHART_PATH} --destination dist
                '''
            }
        }

        stage('Publish Chart') {
            when {
                branch 'main'
            }

            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'helm-registry',
                        usernameVariable: 'REGISTRY_USER',
                        passwordVariable: 'REGISTRY_PASSWORD'
                    )
                ]) {
                    sh '''
                        set -e

                        echo "${REGISTRY_PASSWORD}" | helm registry login ${REGISTRY} --username "${REGISTRY_USER}" --password-stdin

                        PACKAGE=$(find dist -name "*.tgz" | head -1)
                        test -n "${PACKAGE}"

                        helm push "${PACKAGE}" "${OCI_REPOSITORY}"
                    '''
                }
            }
        }
    }

    post {
        success {
            echo 'Helm chart validation, packaging and publishing completed successfully.'
        }

        failure {
            echo 'Jenkins Helm pipeline failed. Check the stage logs.'
        }

        always {
            archiveArtifacts(
                artifacts: 'dist/*.tgz',
                allowEmptyArchive: true
            )
        }
    }
}
