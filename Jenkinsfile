pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
    }

    environment {
        DOCKERHUB_BACKEND = 'shahzaibazeem/rent-a-ride-backend'
        DOCKERHUB_FRONTEND = 'shahzaibazeem/rent-a-ride-frontend'
        IMAGE_TAG = "task15-${BUILD_NUMBER}"
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
                sh 'git log -1 --oneline'
            }
        }

        stage('Build Backend') {
            steps {
                sh '''
                    docker build \
                      -f backend/Dockerfile \
                      -t "$DOCKERHUB_BACKEND:$IMAGE_TAG" \
                      .
                '''
            }
        }

        stage('Build Frontend') {
            steps {
                sh '''
                    docker build \
                      -f client/Dockerfile \
                      --build-arg VITE_FIREBASE_API_KEY="" \
                      --build-arg VITE_RAZORPAY_KEY_ID="" \
                      --build-arg VITE_PRODUCTION_BACKEND_URL="" \
                      -t "$DOCKERHUB_FRONTEND:$IMAGE_TAG" \
                      .
                '''
            }
        }

        stage('Push Images to Docker Hub') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'dockerhub-rent-a-ride',
                        usernameVariable: 'DOCKERHUB_USER',
                        passwordVariable: 'DOCKERHUB_TOKEN'
                    )
                ]) {
                    sh '''
                        set +x
                        set -eu

                        printf '%s' "$DOCKERHUB_TOKEN" | \
                          docker login \
                            --username "$DOCKERHUB_USER" \
                            --password-stdin

                        docker push "$DOCKERHUB_BACKEND:$IMAGE_TAG"
                        docker push "$DOCKERHUB_FRONTEND:$IMAGE_TAG"

                        docker logout
                    '''
                }
            }
        }

        stage('Cleanup Local Images') {
            steps {
                sh '''
                    docker image rm \
                      "$DOCKERHUB_BACKEND:$IMAGE_TAG" \
                      "$DOCKERHUB_FRONTEND:$IMAGE_TAG" \
                      || true
                '''
            }
        }
    }

    post {
        success {
            echo 'Task 15: Docker images successfully pushed. ArgoCD Image Updater will handle GitOps deployment.'
        }

        failure {
            echo 'Task 15 pipeline failed. Check Jenkins stage logs.'
        }
    }
}
