import QtQuick
import org.kde.taskmanager as Tasks

// Plasma reports fullscreen separately from maximization. Only follow the
// foreground window on the island's output, including after a desktop switch.
Tasks.TasksModel {
    id: tasks
    required property var output
    property bool blocked: false
    groupMode: Tasks.TasksModel.GroupDisabled
    function refresh() {
        const index = activeTask
        const area = index.valid ? data(index, Tasks.AbstractTasksModel.ScreenGeometry) : null
        blocked = !!(index.valid && data(index, Tasks.AbstractTasksModel.IsFullScreen)
            && (!area?.width || !output || (area.x === output.x && area.y === output.y)))
    }
    onActiveTaskChanged: refresh()
    onDataChanged: (first, last, roles) => {
        if (activeTask.row >= first.row && activeTask.row <= last.row &&
            (!roles.length || roles.includes(Tasks.AbstractTasksModel.IsFullScreen)
             || roles.includes(Tasks.AbstractTasksModel.ScreenGeometry)))
            refresh()
    }
    onOutputChanged: refresh()
    Component.onCompleted: refresh()
}
