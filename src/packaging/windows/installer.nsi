!include "MUI2.nsh"

Name "Obsidian Fault Script"
!ifndef OUTPUT
	!define OUTPUT "ofs-windows-x64-installer.exe"
!endif
!ifndef DIST_DIR
	!define DIST_DIR "..\..\dist"
!endif
!ifndef ASSETS_DIR
	!define ASSETS_DIR "."
!endif

OutFile "${OUTPUT}"
InstallDir "$PROGRAMFILES64\Obsidian Fault Script"
InstallDirRegKey HKLM "Software\ObsidianFaultScript" "InstallDir"
RequestExecutionLevel admin

!define MUI_ICON "${ASSETS_DIR}\ofs.ico"
!define MUI_UNICON "${ASSETS_DIR}\ofs.ico"
Icon "${ASSETS_DIR}\ofs.ico"
UninstallIcon "${ASSETS_DIR}\ofs.ico"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_LICENSE "${DIST_DIR}\LICENSE.txt"
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES

!insertmacro MUI_LANGUAGE "English"

Section "Install"
	SetOutPath "$INSTDIR"
	DetailPrint "Installing OFS self-hosted compiler"
	File "${DIST_DIR}\ofscc.exe"
	DetailPrint "Installing command wrappers"
	File /nonfatal "${DIST_DIR}\ofs.cmd"
	File /nonfatal "${DIST_DIR}\install.cmd"
	File /nonfatal "${DIST_DIR}\infuse.cmd"
	File /nonfatal "${DIST_DIR}\uncover.cmd"
	File /nonfatal "${DIST_DIR}\reinfuse.cmd"
	File /nonfatal "${DIST_DIR}\ofs.ps1"
	File /nonfatal "${DIST_DIR}\install.ps1"
	File /nonfatal "${DIST_DIR}\infuse.ps1"
	File /nonfatal "${DIST_DIR}\uncover.ps1"
	File /nonfatal "${DIST_DIR}\reinfuse.ps1"
	DetailPrint "Installing runtime dependencies"
	File /nonfatal "${DIST_DIR}\*.dll"
	File /nonfatal "${DIST_DIR}\magma.o"
	DetailPrint "Installing application icon"
	File /oname=ofs.ico "${ASSETS_DIR}\ofs.ico"
	DetailPrint "Installing license terms"
	File /oname=LICENSE.txt "${DIST_DIR}\LICENSE.txt"
	DetailPrint "Installing standard library files"
	SetOutPath "$INSTDIR\stdlib"
	File /nonfatal "${DIST_DIR}\stdlib\*.ofs"
	SetOutPath "$INSTDIR\stdlib\runtime"
	File /nonfatal "${DIST_DIR}\stdlib\runtime\*.ofs"
	DetailPrint "Installing OFS tools (oalc, odlc, ...)"
	SetOutPath "$INSTDIR\tools"
	File /nonfatal "${DIST_DIR}\tools\*.ofs"
	SetOutPath "$INSTDIR\tools\ofsdoc"
	File /nonfatal "${DIST_DIR}\tools\ofsdoc\*"
	SetOutPath "$INSTDIR\tools"
	DetailPrint "Installing OFS compiler sources"
	SetOutPath "$INSTDIR\ofscc"
	File /nonfatal "${DIST_DIR}\ofscc\*.ofs"
	File /nonfatal "${DIST_DIR}\ofscc\README.md"
	SetOutPath "$INSTDIR"

	WriteRegStr HKLM "Software\ObsidianFaultScript" "InstallDir" "$INSTDIR"
	WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\ObsidianFaultScript" "DisplayName" "Obsidian Fault Script"
	WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\ObsidianFaultScript" "UninstallString" "$INSTDIR\uninstall.exe"
	WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\ObsidianFaultScript" "DisplayIcon" "$INSTDIR\ofs.ico"
	WriteUninstaller "$INSTDIR\uninstall.exe"

	; LLVM (clang): o ofs build/run --native gera o .exe com ele. No Linux o pacote declara
	; clang como dependencia; aqui o instalador traz o LLVM pelo winget, se faltar.
	DetailPrint "Checking LLVM (clang), needed to build native programs"
	IfFileExists "$PROGRAMFILES64\LLVM\bin\clang.exe" llvm_ok 0
	nsExec::ExecToLog 'cmd /c where clang'
	Pop $3
	StrCmp $3 "0" llvm_ok 0
	DetailPrint "Installing LLVM with winget (this can take a few minutes)..."
	nsExec::ExecToLog 'winget install --id LLVM.LLVM -e --silent --accept-package-agreements --accept-source-agreements'
	Pop $3
	IfFileExists "$PROGRAMFILES64\LLVM\bin\clang.exe" llvm_ok 0
	MessageBox MB_ICONEXCLAMATION|MB_OK "OFS is installed and 'ofs run' works.$\r$\nTo build native programs (ofs build) LLVM is also needed, and it could not be installed automatically.$\r$\nInstall it with:  winget install LLVM.LLVM$\r$\nor from https://github.com/llvm/llvm-project/releases"
	llvm_ok:

	ReadRegStr $0 HKLM "SYSTEM\CurrentControlSet\Control\Session Manager\Environment" "Path"
	StrCpy $1 "$0;$INSTDIR"
	WriteRegExpandStr HKLM "SYSTEM\CurrentControlSet\Control\Session Manager\Environment" "Path" "$1"
	System::Call 'user32::SendMessageTimeout(i 0xffff, i ${WM_SETTINGCHANGE}, i 0, t "Environment", i 0x2, i 5000, *i .r2)'
SectionEnd

Section "Uninstall"
	Delete "$INSTDIR\ofscc.exe"
	Delete "$INSTDIR\ofs.cmd"
	Delete "$INSTDIR\install.cmd"
	Delete "$INSTDIR\infuse.cmd"
	Delete "$INSTDIR\uncover.cmd"
	Delete "$INSTDIR\reinfuse.cmd"
	Delete "$INSTDIR\ofs.ps1"
	Delete "$INSTDIR\install.ps1"
	Delete "$INSTDIR\infuse.ps1"
	Delete "$INSTDIR\uncover.ps1"
	Delete "$INSTDIR\reinfuse.ps1"
	Delete "$INSTDIR\*.dll"
	Delete "$INSTDIR\magma.o"
	Delete "$INSTDIR\ofs.ico"
	Delete "$INSTDIR\LICENSE.txt"
	Delete "$INSTDIR\uninstall.exe"
	RMDir /r "$INSTDIR\stdlib"
	RMDir /r "$INSTDIR\tools"
	RMDir /r "$INSTDIR\ofscc"
	RMDir "$INSTDIR"

	DeleteRegKey HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\ObsidianFaultScript"
	DeleteRegKey HKLM "Software\ObsidianFaultScript"
SectionEnd
