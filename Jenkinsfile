pipeline {
  agent any
  options {
    timestamps()
    ansiColor('xterm')
    buildDiscarder(logRotator(numToKeepStr: '15'))
  }
  parameters {
    choice(name: 'DEPLOY_STRATEGY', choices: ['rolling', 'blue-green', 'canary', 'ab-testing'], description: 'Choose deployment strategy')
    string(name: 'DOCKER_REGISTRY', defaultValue: 'docker.io', description: 'Docker registry host')
    string(name: 'DOCKER_REPO', defaultValue: 'your-docker-username/aceest-fitness', description: 'Docker repo (e.g. user/aceest-fitness)')
    string(name: 'K8S_NAMESPACE', defaultValue: 'aceest', description: 'Kubernetes namespace')
    string(name: 'IMAGE_TAG', defaultValue: '', description: 'Override image tag (default: commit short SHA)')
  }
  environment {
    REGISTRY_CREDS = credentials('docker-registry-creds')
    KUBECONFIG_CRED = 'kubeconfig-cred'
    SONARQUBE_ENV = 'SonarQube'
  }
  stages {
    stage('Checkout') {
      steps {
        checkout scm
        script {
          env.SHORT_SHA = sh(returnStdout: true, script: "git rev-parse --short HEAD").trim()
          env.TAG = params.IMAGE_TAG?.trim() ? params.IMAGE_TAG.trim() : env.SHORT_SHA
          echo "Using image tag: ${env.TAG}"
        }
      }
    }
    stage('Unit Tests') {
      steps {
        sh '''
          python3 -m venv .venv
          . .venv/bin/activate
          pip install -r requirements.txt
          pytest -q
        '''
      }
      post {
        always { junit '**/pytest*.xml' }
      }
    }
    stage('SonarQube Analysis') {
      steps {
        withSonarQubeEnv("${SONARQUBE_ENV}") {
          sh '''
            . .venv/bin/activate || python3 -m venv .venv && . .venv/bin/activate && pip install -r requirements.txt
            pip install sonar-scanner-cli-wrapper==1.0.1 || true
            if [ -f sonar-project.properties ]; then
              sonar-scanner -Dsonar.projectKey=aceest-fitness -Dsonar.sources=app -Dsonar.python.version=3.11 || true
            else
              echo "No sonar-project.properties found, skipping..."
            fi
          '''
        }
      }
    }
    stage('Build Image') {
      steps {
        script {
          sh """
            docker login -u ${REGISTRY_CREDS_USR} -p ${REGISTRY_CREDS_PSW} ${params.DOCKER_REGISTRY}
            docker build -t ${params.DOCKER_REGISTRY}/${params.DOCKER_REPO}:${env.TAG} .
          """
        }
      }
    }
    stage('Push Image') {
      steps {
        sh "docker push ${params.DOCKER_REGISTRY}/${params.DOCKER_REPO}:${env.TAG}"
      }
    }
    stage('Deploy to Kubernetes') {
      steps {
        withCredentials([file(variable: 'KUBECONFIG', credentialsId: "${KUBECONFIG_CRED}")]) {
          sh '''
            export KUBECONFIG=$KUBECONFIG
            chmod +x scripts/deploy.sh
            IMAGE=${DOCKER_REGISTRY}/${DOCKER_REPO}:${TAG} \
            NAMESPACE=${K8S_NAMESPACE} \
            STRATEGY=${DEPLOY_STRATEGY} \
            ./scripts/deploy.sh
          '''
        }
      }
    }
  }
  post {
    success { echo 'Pipeline completed successfully.' }
    failure { echo 'Pipeline failed.' }
  }
}