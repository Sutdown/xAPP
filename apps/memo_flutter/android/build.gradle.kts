allprojects {
    repositories {
        // 国内镜像优先，避免访问 google()/mavenCentral() 超时
        maven { url = uri("https://maven.aliyun.com/repository/google") }
        maven { url = uri("https://maven.aliyun.com/repository/central") }
        maven { url = uri("https://maven.aliyun.com/repository/public") }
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

// 部分插件（image_picker_android 等）自带的 Kotlin lint 检查与当前 AGP 内置的
// lint 版本不兼容，release 构建会在 lintVitalAnalyzeRelease 阶段抛
// NoSuchMethodError: JavaDocParser.parseDataItem 而中断。
// 这类检查只做静态提示、不产出 APK，对自用构建没有价值，在图构建完成后统一关掉。
gradle.taskGraph.whenReady {
    allTasks.filter { it.name.startsWith("lintVital") }.forEach { it.enabled = false }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
