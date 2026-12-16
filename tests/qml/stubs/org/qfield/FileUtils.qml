pragma Singleton
import QtQuick
// Forwards to the Python backend, so byte arrays convert as they do for QField's C++ FileUtils
QtObject {
    function isWithinProjectDirectory(path) { return fileBackend.isWithinProjectDirectory(path) }
    function readFileContent(path) { return fileBackend.readFileContent(path) }
    function writeFileContent(path, content) { return fileBackend.writeFileContent(path, content) }
}
