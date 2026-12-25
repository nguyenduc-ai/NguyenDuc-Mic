@echo off
title Cai dat Nguyen Duc Mic Offline
setlocal
set "NGUON=%~dp0win"
set "DICH=%LOCALAPPDATA%\NguyenDucMicOffline"
set "CSC=%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
echo.
echo  NGUYEN DUC MIC OFFLINE - Noi la ra chu, khong can mang, khong can tai khoan
echo.
if not exist "%NGUON%\mo-hinh\encoder.onnx" (
  echo  BAN CHUA GIAI NEN FILE ZIP.
  echo  Dong cua so nay, bam chuot phai vao file ZIP, chon "Extract All" / "Giai nen tat ca",
  echo  roi mo thu muc vua giai nen va bam dup lai file CAI-DAT.bat.
  goto loi
)
if not exist "%CSC%" (
  echo  May nay khong phai Windows 64-bit hoac thieu .NET Framework 4, chua cai duoc.
  goto loi
)
taskkill /im NguyenDucMicOffline.exe /f >nul 2>&1
taskkill /im NguyenDucMic.exe /f >nul 2>&1
if not exist "%DICH%\mo-hinh" mkdir "%DICH%\mo-hinh"
echo  [1/3] Dang chep bo nghe tieng Viet...
copy /y "%NGUON%\mo-hinh\*" "%DICH%\mo-hinh\" >nul || goto loichep
copy /y "%NGUON%\thu-vien\*.dll" "%DICH%\" >nul || goto loichep
copy /y "%~dp0GIAY-PHEP.txt" "%DICH%\" >nul 2>&1
echo  [2/3] Dang tao phan mem...
"%CSC%" /nologo /nowarn:0108 /target:winexe /platform:x64 /optimize+ /codepage:65001 /define:OFFLINE /out:"%DICH%\NguyenDucMicOffline.exe" /win32icon:"%NGUON%\mic.ico" /res:"%~dp0anh-dai-dien.png",anh-dai-dien.png /r:System.Windows.Forms.dll /r:System.Drawing.dll /r:Microsoft.VisualBasic.dll /r:System.Core.dll "%NGUON%\Loi.cs" "%NGUON%\App.cs" "%NGUON%\MayNghe.cs"
if errorlevel 1 (
  echo  KHONG TAO DUOC PHAN MEM. Chup man hinh nay gui nguoi ho tro.
  goto loi
)
echo  [3/3] Dang tao loi tat...
powershell -NoProfile -Command "foreach($k in 'Programs','Desktop'){$s=(New-Object -ComObject WScript.Shell).CreateShortcut([Environment]::GetFolderPath($k)+'\Nguyen Duc Mic Offline.lnk'); $s.TargetPath=$env:DICH+'\NguyenDucMicOffline.exe'; $s.Save()}" >nul 2>&1
start "" "%DICH%\NguyenDucMicOffline.exe"
echo.
echo  CAI XONG! Nut micro co anh Nguyen Duc nam o goc phai man hinh.
echo  Shift 2 lan: bat dau noi.   Shift 1 lan: dung, chu tu hien ra.
echo  Mo lai: bam dup bieu tuong "Nguyen Duc Mic Offline" ngoai man hinh.
echo.
pause
exit /b 0
:loichep
echo  KHONG CHEP DUOC TEP. Kiem tra o C con trong it nhat 300 MB roi chay lai.
:loi
echo.
pause
exit /b 1
