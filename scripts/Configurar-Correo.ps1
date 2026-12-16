# Ejecutar personalmente. La credencial nunca se imprime ni se incluye en argumentos.
$ErrorActionPreference='Stop'
$guiRoot=Split-Path -Parent $PSScriptRoot
$guiMailFile=Join-Path $guiRoot '.runtime\mail-local.properties'
$guiSecure=Read-Host 'Contraseña de aplicación de unidsistemas89@gmail.com (no la habitual)' -AsSecureString
$guiPointer=[Runtime.InteropServices.Marshal]::SecureStringToBSTR($guiSecure)
try {
 $guiPassword=[Runtime.InteropServices.Marshal]::PtrToStringBSTR($guiPointer).Replace(' ','')
 if($guiPassword -notmatch '^[a-zA-Z0-9]{16}$'){throw 'La contraseña de aplicación debe tener 16 caracteres. No se guardó ningún cambio.'}
 $guiBytes=New-Object byte[] 32
 $guiRandom=[Security.Cryptography.RandomNumberGenerator]::Create()
 try {$guiRandom.GetBytes($guiBytes)} finally {$guiRandom.Dispose()}
 $guiSecret=([BitConverter]::ToString($guiBytes)).Replace('-','')
 $guiContent=@"
# Configuración local privada. No incluir en Git ni compartir.
gui.mail.enabled=true
spring.mail.host=smtp.gmail.com
spring.mail.port=587
spring.mail.username=unidsistemas89@gmail.com
gui.mail.from=unidsistemas89@gmail.com
spring.mail.password=$guiPassword
gui.recovery.secret=$guiSecret
"@
 # Limitar lectura antes de escribir secretos: únicamente esta cuenta de Windows y SYSTEM.
 if(-not (Test-Path -LiteralPath $guiMailFile)){[IO.File]::WriteAllText($guiMailFile,'')}
 $guiAcl=New-Object Security.AccessControl.FileSecurity
 $guiAcl.SetAccessRuleProtection($true,$false)
 $guiIdentity=[Security.Principal.WindowsIdentity]::GetCurrent().User
 $guiAcl.SetOwner($guiIdentity)
 foreach($guiSid in @($guiIdentity,[Security.Principal.SecurityIdentifier]::new('S-1-5-18'))){
  $guiRule=[Security.AccessControl.FileSystemAccessRule]::new($guiSid,[Security.AccessControl.FileSystemRights]::FullControl,[Security.AccessControl.AccessControlType]::Allow)
  $guiAcl.AddAccessRule($guiRule)
 }
 Set-Acl -LiteralPath $guiMailFile -AclObject $guiAcl
 [IO.File]::WriteAllText($guiMailFile,$guiContent,[Text.UTF8Encoding]::new($false))
 Write-Host 'Correo configurado localmente. Reinicia GUI Local en IntelliJ.'
} finally {
 [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($guiPointer)
 $guiPassword=$null;$guiContent=$null;$guiSecret=$null;$guiSecure.Dispose()
}
