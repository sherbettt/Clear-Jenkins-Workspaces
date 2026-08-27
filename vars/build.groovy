def isNodeAvailable(String nodeName) {
    try {
        node(nodeName) { return true }
        echo "Узел ${nodeName} доступен"
        return true
    } catch (e) {
        echo "Узел ${nodeName} недоступен: ${e.message}"
        return false
    }
}  

def FreeSpace(String nodeName = "", int thresholdKB = 2000000) {
    def freeSpaceKB = sh(
        script: "df /tmp --output=avail | tail -1 | tr -d ' '",
        returnStdout: true
    ).trim().toInteger()

    def freeSpaceHuman = sh(
        script: "df --si -h /tmp --output=avail | tail -1 | tr -d ' '",
        returnStdout: true
    ).trim()

    echo "Свободное место ${nodeName}: ${freeSpaceHuman} GB = ${freeSpaceKB} KB"

    if (freeSpaceKB < thresholdKB) {
        error "⚠️ Недостаточно места (${freeSpaceHuman}) на ${nodeName} для выполнения задачи ⚠️"
    } else {
        echo "Проверка места пройдена на ${nodeName}"
        return true
    }

    /**
    // возможен вариант без else, т.к. error прерывает выполнение скрипта
    if (freeSpaceKB < thresholdKB) {
        echo "⚠️ Недостаточно места на ${nodeName} для выполнения задачи (${freeSpaceHuman}) ⚠️"
        return false
    }

    echo "Проверка места пройдена на ${nodeName}"
    return true
    **/
}



def PostAction() {
    node {
        // Уведомление
        notify.TGNotify("Сборка $BUILD_ID завершена со статусом ${currentBuild.result}. Проект $JOB_NAME. Подробнее: $BUILD_URL")
        
        echo "Длительность сборки: ${currentBuild.duration} ms"
        echo "Номер сборки: $BUILD_ID"
        echo "Проект: $JOB_NAME"
        echo "Ссылка: $BUILD_URL"
    }
}

return this

/** 
https://jenkins.runtel.ru/manage/configure
добавление shared library

**/
