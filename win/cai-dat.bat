@echo off
rem Cai Nguyen Duc Mic cho Windows 10/11: bien dich bang csc.exe co san trong Windows (.NET Framework 4), khong can cai them.
chcp 65001 >nul
setlocal
set "NGUON=%~dp0"
set "DICH=%LOCALAPPDATA%\NguyenDucMic"
set "CSC=%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if not exist "%CSC%" set "CSC=%WINDIR%\Microsoft.NET\Framework\v4.0.30319\csc.exe"
if not exist "%CSC%" (
  echo Khong tim thay .NET Framework 4. Bat tinh nang ".NET Framework 4.8" trong Windows Features roi chay lai.
  pause & exit /b 1
)
if not exist "%DICH%" mkdir "%DICH%"
taskkill /im NguyenDucMic.exe /f >nul 2>&1
echo Dang bien dich Nguyen Duc Mic...
"%CSC%" /nologo /target:winexe /optimize+ /codepage:65001 /out:"%DICH%\NguyenDucMic.exe" /win32icon:"%NGUON%mic.ico" /res:"%NGUON%..\anh-dai-dien.png",anh-dai-dien.png /r:System.Windows.Forms.dll /r:System.Drawing.dll /r:Microsoft.VisualBasic.dll /r:System.Core.dll "%NGUON%Loi.cs" "%NGUON%App.cs"
if errorlevel 1 (
  echo.
  echo BIEN DICH LOI. Chup man hinh nay gui nguoi ho tro.
  pause & exit /b 1
)
rem Loi tat Start Menu
powershell -NoProfile -Command "$s=(New-Object -ComObject WScript.Shell).CreateShortcut([Environment]::GetFolderPath('Programs')+'\Nguyen Duc Mic.lnk'); $s.TargetPath='%DICH%\NguyenDucMic.exe'; $s.Save()" >nul 2>&1
echo Da cai: %DICH%\NguyenDucMic.exe
start "" "%DICH%\NguyenDucMic.exe"
endlocal
