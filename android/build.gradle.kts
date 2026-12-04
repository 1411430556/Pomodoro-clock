allprojects {
    repositories {
        // 国内镜像优先（仅在本地设置了 GRADLE_MAVEN_MIRROR 时生效，CI 上走官方源）
        val mirror = System.getenv("GRADLE_MAVEN_MIRROR")
        if (!mirror.isNullOrBlank()) {
            maven {
                url = uri(mirror)
                isAllowInsecureProtocol = false
            }
        }
        google()
        mavenCentral()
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
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
