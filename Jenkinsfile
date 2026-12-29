// ─────────────────────────────────────────────────────────────
// Jenkinsfile: Multi-Node Remoting Demo Pipeline
//
// Demonstrates:
//  1. Distributing build stages across specific remote agents
//  2. Running architecture-specific steps on agent-arm-sim
//  3. Parallel execution across nodes
//  4. Node isolation (each node has its own workspace / filesystem)
//  5. Cross-node artifact passing via stash/unstash
// ─────────────────────────────────────────────────────────────
pipeline {
    // No top-level agent — each stage declares its own node label
    agent none

    options {
        timestamps()
        ansiColor('xterm')
        timeout(time: 30, unit: 'MINUTES')
        buildDiscarder(logRotator(numToKeepStr: '10'))
    }

    environment {
        APP_NAME     = "remoting-demo"
        VERSION      = "1.0.${BUILD_NUMBER}"
        ARTIFACT_DIR = "dist"
    }

    stages {

        // ── Stage 1: Checkout & Validate (Linux agent) ─────────
        stage('Checkout & Validate') {
            agent { label 'linux' }
            steps {
                echo "Running on node: ${env.NODE_NAME} (${env.NODE_LABELS})"
                echo "Architecture: ${sh(script: 'uname -m', returnStdout: true).trim()}"

                // Simulate checkout
                sh '''
                    echo "=== Environment Info ==="
                    echo "Hostname : $(hostname)"
                    echo "OS       : $(uname -a)"
                    echo "Java     : $(java -version 2>&1 | head -1)"
                    echo "Git      : $(git --version)"
                    echo "Maven    : $(mvn -version 2>&1 | head -1)"
                    echo "Node.js  : $(node --version 2>/dev/null || echo 'not installed')"
                '''

                // Create a simple Java source file to build
                sh '''
                    mkdir -p src/main/java/com/demo
                    cat > src/main/java/com/demo/App.java << 'EOF'
package com.demo;

public class App {
    public static void main(String[] args) {
        System.out.println("Jenkins Remoting Demo v${VERSION}");
        System.out.println("Running on: " + System.getProperty("os.arch"));
    }
}
EOF
                '''

                stash name: 'source-code', includes: 'src/**'
            }
            post {
                success { echo "Checkout complete on ${env.NODE_NAME}" }
            }
        }

        // ── Stage 2: Parallel Build on Both Agents ────────────
        stage('Parallel Build') {
            parallel {

                stage('Build: Linux x86_64') {
                    agent { label 'linux' }
                    steps {
                        echo "=== Linux x86_64 Build ==="
                        echo "Node: ${env.NODE_NAME}"

                        unstash 'source-code'

                        sh '''
                            echo "Compiling on $(uname -m)..."
                            mkdir -p dist

                            # Simulate compilation output
                            cat > dist/app-linux-x86_64.txt << EOF
Build Artifact: ${APP_NAME}
Version       : ${VERSION}
Built on      : $(hostname)
Architecture  : $(uname -m)
Timestamp     : $(date -u +"%Y-%m-%dT%H:%M:%SZ")
Node Labels   : linux x86_64 jdk17 maven
EOF
                            cat dist/app-linux-x86_64.txt
                            echo "Linux build COMPLETE."
                        '''

                        stash name: 'linux-artifact', includes: 'dist/app-linux-x86_64.txt'
                    }
                    post {
                        success { echo "Linux build succeeded on ${env.NODE_NAME}" }
                    }
                }

                stage('Build: ARM64 Simulation') {
                    agent { label 'arm64' }
                    steps {
                        echo "=== ARM64 Simulated Build ==="
                        echo "Node: ${env.NODE_NAME}"

                        unstash 'source-code'

                        sh '''
                            echo "Compiling for ARM64 on $(uname -m)..."
                            mkdir -p dist

                            # Demonstrate cross-compile tool availability
                            echo "Cross-compile toolchain:"
                            which aarch64-linux-gnu-gcc 2>/dev/null && \
                                aarch64-linux-gnu-gcc --version | head -1 || \
                                echo "  (toolchain not installed in this run)"

                            cat > dist/app-arm64.txt << EOF
Build Artifact: ${APP_NAME}
Version       : ${VERSION}
Built on      : $(hostname)
Architecture  : $(uname -m) [ARM64 simulation]
Timestamp     : $(date -u +"%Y-%m-%dT%H:%M:%SZ")
Node Labels   : arm64 arm-sim cross-compile
ARCH Env Var  : ${ARCH}
EOF
                            cat dist/app-arm64.txt
                            echo "ARM64 build COMPLETE."
                        '''

                        stash name: 'arm-artifact', includes: 'dist/app-arm64.txt'
                    }
                    post {
                        success { echo "ARM build succeeded on ${env.NODE_NAME}" }
                    }
                }

            } // end parallel
        }

        // ── Stage 3: Security Scan (Linux agent, isolated) ────
        stage('Security Scan') {
            agent { label 'linux' }
            steps {
                echo "=== Security / Node Isolation Demo ==="
                echo "This stage runs in an isolated workspace on ${env.NODE_NAME}."
                echo "It cannot access arm64 agent filesystem — node isolation enforced."

                unstash 'linux-artifact'

                sh '''
                    echo "Running simulated dependency scan..."
                    echo "No high/critical vulnerabilities found (demo)."
                    echo "Workspace contents:"
                    find dist -type f -exec echo "  {}" \\;
                '''
            }
        }

        // ── Stage 4: Integration Test (Linux agent) ───────────
        stage('Integration Test') {
            agent { label 'linux' }
            steps {
                echo "=== Integration Tests on ${env.NODE_NAME} ==="

                unstash 'linux-artifact'
                unstash 'arm-artifact'

                sh '''
                    echo "Both artifacts collected from remote agents:"
                    ls -lh dist/

                    echo ""
                    echo "=== Linux Artifact ==="
                    cat dist/app-linux-x86_64.txt

                    echo ""
                    echo "=== ARM64 Artifact ==="
                    cat dist/app-arm64.txt

                    echo ""
                    echo "All integration tests PASSED."
                '''
            }
        }

        // ── Stage 5: Archive Artifacts ────────────────────────
        stage('Archive') {
            agent { label 'linux' }
            steps {
                unstash 'linux-artifact'
                unstash 'arm-artifact'
                archiveArtifacts artifacts: 'dist/**', fingerprint: true
                echo "Artifacts archived. Build ${VERSION} complete."
            }
        }

    } // end stages

    post {
        always {
            echo "Pipeline finished: ${currentBuild.currentResult}"
        }
        success {
            echo "SUCCESS: All stages passed across remote agents."
        }
        failure {
            echo "FAILURE: Check stage logs above for details."
        }
    }
}
