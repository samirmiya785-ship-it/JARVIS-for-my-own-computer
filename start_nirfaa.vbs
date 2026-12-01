Set WshShell = createObject("WScript.Shell")
Set FileSystem = CreateObject("Scripting.FileSystemObject")
ScriptFolder = FileSystem.GetParentFolderName(WScript.ScriptFullName)
NodePath = WshShell.Exec("where.exe node.exe").StdOut.ReadLine()
AssistantPath = FileSystem.BuildPath(ScriptFolder, "nirfaa.js")
WshShell.Run """" & NodePath & """ """ & AssistantPath & """", 0, false