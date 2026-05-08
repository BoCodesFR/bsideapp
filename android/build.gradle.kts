allprojects {
    repositories {
        google()
        mavenCentral()
        flatDir {
            dirs(file("app/libs"))
        }
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)

    afterEvaluate {
        // 1. Fix the Namespace for Spotify SDK
        if (project.name == "spotify_sdk") {
            extensions.configure<com.android.build.gradle.LibraryExtension> {
                namespace = "de.minimalme.spotify_sdk"

                // FORCE JAVA TO 17 HERE
                compileOptions {
                    sourceCompatibility = JavaVersion.VERSION_17
                    targetCompatibility = JavaVersion.VERSION_17
                }
            }

            // 2. The Manifest Scrubber
            tasks.withType<com.android.build.gradle.tasks.ProcessLibraryManifest> {
                doFirst {
                    val manifestFile = mainManifest.get().asFile
                    if (manifestFile.exists()) {
                        val content = manifestFile.readText()
                        val updatedContent = content.replace("package=\"de.minimalme.spotify_sdk\"", "")
                        manifestFile.writeText(updatedContent)
                    }
                }
            }
        }

        // 3. FORCE KOTLIN TO 17
        tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
            kotlinOptions {
                jvmTarget = "17"
            }
        }
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}