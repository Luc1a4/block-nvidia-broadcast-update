Set f=CreateObject("Scripting.FileSystemObject")
d=f.GetParentFolderName(WScript.ScriptFullName)
CreateObject("WScript.Shell").Run "powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & d & "\Guard-Watch.ps1""", 0, True