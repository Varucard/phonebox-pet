' Runs a script of this folder without a console window: no argument starts the watcher, "window" the window, "web" the phone page,
' "do N" a button, and "do" alone (the shortcut tapped on the panel, without a number) the window
Set a = WScript.Arguments
d = CreateObject("Scripting.FileSystemObject").GetParentFolderName(WScript.ScriptFullName)
c = "watch.ps1"""
If a.Count = 1 Then
  If a(0) = "window" Or a(0) = "do" Then c = "window.ps1"""
  If a(0) = "web" Then c = "web.ps1"""
End If
If a.Count = 2 Then
  If a(0) = "do" Then
    If IsNumeric(a(1)) Then c = "do.ps1"" -Do " & CInt(a(1)) Else c = "window.ps1"""
  End If
End If
CreateObject("WScript.Shell").Run "powershell.exe -NoProfile -ExecutionPolicy Bypass -File """ & d & "\" & c, 0, False
