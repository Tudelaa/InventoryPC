<# inventoryPC 1.20

.SYNOPSIS

This script generates a full inventory from your computer device.


.DESCRIPTION

This script generate a full inventory from your computer device including:

- HOSTNAME
- OS 
- RAM
- SERIAL NUMBER
- MODEL
- MICROPROCESSOR
- WINDOWS LICENSE
- SSID AND PASSWORD
- IP ADDRESS
- WIFI HARDWARE
- USER
- S.M.A.R.T HD Status
- MB/S SPEED WRITE IN HD
- TOTAL SIZE AND FREE SPACE IN ALL VOLUMES 

Written: Antonio Tudela 

.PARAMETER

-Output

use -Output "table" to get the data in a graphical table or -Output "CMD" if you want to see the data directly in yout console
use -WiFi "yes" to get the WiFi SSID and password or "no" if you want to see the data without the WiFi password


.VERSION HISTORY

# Version 1.30

# Added the function Get-Printers to get all printers installed in your computer and added this function to the final inventory object $systeminfo
# Added Get-diskInventory function to get all physical and logical disks in a more friendly way and added this function to the final inventory object $systeminfo
# the function get-diskmeasures was full rewrite getting the writte HD results in MB/s with better performance fixing some issues in the code and added some new functions substitute lineal code to do it more "friendly"
# Added the parameter -WiFi "yes" to get the WiFi SSID and password or "no" if you want to see the inventory withour show this critical information

# Version 1.20

# Added the function Get-Diskmeasures to get the writte HD results in MB/s
# Added the function Get-WifiHardware to check if Wifi Hardware exist without check the drivers
# Added the parameter -Output "table" to get the data in a graphical table or -Output "CMD" if you want to see the data directly in yout console
# fixed the function Get-WiFi_SSID_Password
# fixed some issues in code and added some new functions substitute lineal code to do itmore "friendly"


# Version 1.10
# get some extra values from get-computerinfo instead of systeminfo.
# added microprocessor info
# added kind license activation -OEM or KMS-
# added S.M.A.R.T physical disk values
#>



Param(

       [String]$Output="table",  # use -Output "table" to get the data in a graphical table or "CMD" if you want to see the data directly in yout console
       [String]$WiFi="no"  # use -WiFi "yes" to get the WiFi SSID and password or "no" if you want to see the data without the WiFi password
     )



function Get-Diskmeasures {

    <#
    .SYNOPSIS
        Measures disk sequential write speed in MB/s.

    .DESCRIPTION
        Creates a temporary file and measures the time required
        to write data to disk.

        Uses FileStream with 1 MB blocks to reduce memory usage.
        Flushes the file before stopping the timer.

    .PARAMETER Drive
        Drive to test. Default is C:

    .PARAMETER Path
        Directory used for the temporary test file.

    .PARAMETER SizeMB
        Size of the test file in MB. Default is 500.

    .EXAMPLE
        Get-Diskmeasures

    .EXAMPLE
        Get-Diskmeasures -Drive "D:" -SizeMB 1024

    .EXAMPLE
        Get-Diskmeasures -Drive "C:" -Path "\Temp" -SizeMB 500
    #>

    [CmdletBinding()]
    param (
        [string]$Drive = "C:",

        [string]$Path = "\testdiskvelocity",

        [ValidateRange(1, 10240)]
        [int]$SizeMB = 500
    )

    $BufferSize = 1MB
    $Buffer = New-Object byte[] $BufferSize

    $Random = [System.Random]::new()
    $Random.NextBytes($Buffer)

    $TestDirectory = Join-Path -Path $Drive -ChildPath $Path.TrimStart('\')

    $TestFile = Join-Path -Path $TestDirectory -ChildPath (
        "disk_test_{0}.tmp" -f [guid]::NewGuid()
    )

    $FileStream = $null
    $Stopwatch = [System.Diagnostics.Stopwatch]::new()

    try {

        # Create directory if it does not exist
        if (-not (Test-Path -LiteralPath $TestDirectory)) {
            New-Item -Path $TestDirectory -ItemType Directory -Force -ErrorAction Stop | Out-Null
        }

        # Open file for sequential writing
        $FileStream = [System.IO.FileStream]::new(
            $TestFile,
            [System.IO.FileMode]::CreateNew,
            [System.IO.FileAccess]::Write,
            [System.IO.FileShare]::None,
            $BufferSize,
            [System.IO.FileOptions]::SequentialScan
        )

        # Start measurement
        $Stopwatch.Start()

        for ($i = 0; $i -lt $SizeMB; $i++) {

            $FileStream.Write(
                $Buffer,
                0,
                $Buffer.Length
            )

        }

        # Flush data to storage
        $FileStream.Flush($true)

        # Stop measurement
        $Stopwatch.Stop()

        $ElapsedSeconds = $Stopwatch.Elapsed.TotalSeconds

        $WriteSpeed = $SizeMB / $ElapsedSeconds

        # Return measurement
        return $WriteSpeed

    }
    catch {

        Write-Error "Disk measurement failed: $($_.Exception.Message)"

    }
    finally {

        if ($null -ne $Stopwatch) {
            $Stopwatch.Stop()
        }

        if ($null -ne $FileStream) {
            $FileStream.Dispose()
        }

        if (Test-Path -LiteralPath $TestFile) {
            Remove-Item -LiteralPath $TestFile -Force -ErrorAction SilentlyContinue
        }

    }

}




function Get-WifiHardware { 

                           <#
                            .SYNOPSIS
                            Returns the WiFi brand/manufacture and model without check the drivers
                        
                            .DESCRIPTION
                            This function WiFi check the brand/manufacture and model using Get-CimInstance
 
                            .PARAMETER NO
 
                            #>
                           
                           [int]$counter = 0
                           $wifiAdapters = Get-CimInstance -ClassName Win32_NetworkAdapter | Where-Object { $_.PhysicalAdapter -eq $true -and $_.NetConnectionID -like "*Wi-Fi*" }
 
                           if ($wifiAdapters) {
     
    

                                        
                                                $Manufacture_Model = "Model: $($wifiAdapters.Name)"


                                               } 

                            else {
                   
                                     $Manufacture_Model = "No Wi-Fi hardware detected."
                                 }
 
 
                            return $Manufacture_Model

                          }



function Get-WindowsLicense {


                            <#

                            .SYNOPSIS
                            Returns if your Windows device has OEM or KMS license
                        
                            .DESCRIPTION
                            This function runs get-wmiObject to get the SoftwareLicenseService and check if this one returns OEM,KMS or UNKNOWN with friendly msg
 
                            .PARAMETER NO
 
                            #>
                             

                            $licenseKMS_or_OEM = get-wmiObject -query "select * from SoftwareLicensingService"

                            if ($licenseKMS_or_OEM.SubscriptionEdition -eq "UNKNOWN") { 

                                                          
                                                           
                                                          #Add-Member -InputObject $systeminfo -MemberType NoteProperty -Name License -Value $licenseKMS_or_OEM.SubscriptionEdition
                                                          $Windows_License = "I cannot determine if it is an OEM or KMS license"
                                                          return $Windows_License

                                                          }

                                                          elseif ($null -ne $licenseKMS_or_OEM.OA3XOriginalProductKey) { 

                                                              #Add-Member -InputObject $systeminfo NoteProperty -Name OEMLicense $licenseKMS_or_OEM.OA3XOriginalProductKey 
                                                              $Windows_License = "You have OEM license: $($licenseKMS_or_OEM.OA3XOriginalProductKey)"
                                                              return $Windows_License


                                                              } 

                                                           elseif ($null -ne $licenseKMS_or_OEM.DiscoveredKeyManagementServiceMachineName) { 

                                                               # Add-Member -InputObject $systeminfo NoteProperty -Name KMS_Server_License $licenseKMS_or_OEM.DiscoveredKeyManagementServiceMachineName
                                                               $Windows_License = "You have KMS license: $($licenseKMS_or_OEM.DiscoveredKeyManagementServiceMachineName)"
                                                               return $Windows_License 

                                                              } 
                
                             
                             }




function Get-WiFi_SSID_Password {


                            <#
                            .SYNOPSIS
                            
                            get full wifi values with Netsh CMD command in case that service was enbaled and Returns SSID and Password if you have WiFi service enabled
                        
                            .DESCRIPTION
                            get full wifi values with Netsh CMD command in case that service was enbaled and Returns SSID and Password if you have WiFi service enabled
 
                            .PARAMETER No
 
                            #>
                               
                     

                                $wifiservice = (Get-Service -Name WlanSvc).Status

                                
                                
                                
                                if ($wifiservice -eq "Stopped")  { 
                                
                                                                   $NOSSID = "WiFi NOT DETECTED"
                                                                   $PASSWORD = "Wifi NOT DETECTED"

                                                                   return [PSCustomObject]@{

                                                                                            SSID = $NOSSID
                                                                                            PASSWORD = $PASSWORD
                                                                                            }
                                                                              
                                                                  } elseif ($wifiservice -ne "Stopped") { 

                                                                                                        # search in English
                                                                                                        $wifi = (netsh wlan show profiles) | Select-String "\:(.+)$" | %{$name=$_.Matches.Groups[1].Value.Trim(); $_} | %{(netsh wlan show profile name="$name" key=clear)} | Select-String "Key Content\W+\:(.+)$" | %{$pass=$_.Matches.Groups[1].Value.Trim(); $_} | %{[PSCustomObject]@{ PROFILE_NAME=$name;PASSWORD=$pass }} 
                                                                                                        
                                                                                                        # if doesn´t work, search in Spanish

                                                                                                        if($wifi -eq $null) { 
                                                                                                        
                                                                                                                            $wifi = (netsh wlan show profiles) | Select-String "\:(.+)$" | %{$name=$_.Matches.Groups[1].Value.Trim(); $_} | %{(netsh wlan show profile name="$name" key=clear)} | Select-String "Contenido de la clave\W+\:(.+)$" | %{$pass=$_.Matches.Groups[1].Value.Trim(); $_} | %{[PSCustomObject]@{ PROFILE_NAME=$name;PASSWORD=$pass }}   
                                                                                                                            }



                                                                                                        if ($null -ne $wifi.PROFILE_NAME -or $null -ne $wifi.PASSWORD) { 

                                                               #Add-Member -InputObject $systeminfo -MemberType NoteProperty -Name SSID $wifi.PROFILE_NAME
                                                               #Add-Member -InputObject $systeminfo -MemberType NoteProperty -Name Password $wifi.PASSWORD
                                                              
                                                                                                                                                                         return [PSCustomObject]@{

                                                                                                                                                                         SSID = $wifi.PROFILE_NAME
                                                                                                                                                                         PASSWORD = $wifi.PASSWORD
  
   
  
                                                                                                                                                                                                 }

                                                                                                                                                                         } 
                                                                                 
                                                                                                         } 
                            
                                                                      
                                                                    
                                                      
                                                                 
                                }        



function Get-Printers {

                            <#
                            .SYNOPSIS
                            Returns all printers installed in your computer
                        
                            .DESCRIPTION
                            This function runs get-wmiObject to get the Win32_Printer and return all printers installed in your computer
 
                            .PARAMETER NO
 
                            #>
                             

                          $ErrorActionPreference = "Stop"

                          $PrinterInventory = [PSCustomObject]@{}

                          $Printers = Get-Printer | Sort-Object Name

                           if (-not $Printers) {
                                                $PrinterList = "No printers installed"
                                                return $PrinterList

                                                }

                        $PrinterList = foreach ($Printer in $Printers) {

                        $Name   = $Printer.Name
                        $Driver = $Printer.DriverName
                        $Port   = $Printer.PortName

                       Add-Member -InputObject $PrinterInventory -MemberType NoteProperty -Name $Name -Value $Name
                       Add-Member -InputObject $PrinterInventory -MemberType NoteProperty -Name "$Name Driver" -Value $Driver
                       Add-member -InputObject $PrinterInventory -MemberType NoteProperty -Name "$Name Port" -Value $Port

                                                                        }

                      return $Printerinventory

  
}


function Get-DiskInventory {

                             $DiskInventory = [PSCustomObject]@{}

                             # Physical disks
                             $PhysicalDisks = Get-PhysicalDisk

                             [int]$counter = 0

                             foreach ($pd in $PhysicalDisks) {

                                                                  $DiskName = "Physical Disk $counter"
                                                                  $DiskStatus = "S.M.A.R.T Status Physical Disk $counter"

                                                                  Add-Member -InputObject $DiskInventory -MemberType NoteProperty -Name $DiskName -Value $pd.FriendlyName

                                                                 Add-Member -InputObject $DiskInventory -MemberType NoteProperty -Name $DiskStatus -Value $pd.HealthStatus

                                                                 $counter++
                                                               }

                                                                 # Logical disks
                                                                $LogicalDisks = Get-CimInstance Win32_LogicalDisk | Where-Object { $_.DriveType -eq 3 }

                                                                 [int]$counter = 0

                                                                 foreach ($disk in $LogicalDisks) {

                                                                                                      $DriveName = "Drive$counter"
                                                                                                      $DiskSpeed = "Write speed MB/S in $($disk.DeviceID)"
                                                                                                      $TotalSize = "Total_Size_in_GB in Drive $counter"
                                                                                                      $FreeSpace = "Total_Freespace_GB in Drive $counter"

                                                                                                      $Speed = Get-Diskmeasures -Drive $disk.DeviceID

                                                                                                     $SizeGB = [math]::Round($disk.Size / 1GB, 2)
                                                                                                     $FreeGB = [math]::Round($disk.FreeSpace / 1GB, 2)

                                                                                                     Add-Member -InputObject $DiskInventory -MemberType NoteProperty -Name $DriveName -Value $disk.DeviceID

                                                                                                     Add-Member -InputObject $DiskInventory -MemberType NoteProperty -Name $DiskSpeed -Value $Speed

                                                                                                     Add-Member -InputObject $DiskInventory -MemberType NoteProperty -Name $TotalSize -Value $SizeGB

                                                                                                     Add-Member -InputObject $DiskInventory -MemberType NoteProperty -Name $FreeSpace -Value $FreeGB

                                                                                                     $counter++
   
                                                                                                     }

                                                                 return $DiskInventory
                                }




# get different variables to make inventory with some cmd-lets commands

$values = Get-ComputerInfo
$net_values = Get-NetIPConfiguration
$Wifi_Values = Get-WiFi_SSID_Password

# make systeminfo new object where we will save all inventory info


$systeminfo = [PSCustomObject]@{


  hostname= $values.CsName 
  OS= $values.OsName
  RAM = $values.OsTotalVisibleMemorySize/(1024*1024)
  Serial_Number = $values.BiosSeralNumber
  Model = $values.CsModel
  Microprocessor = $values.CsProcessors.Name
  Windows_License = Get-WindowsLicense
  ipaddress = $net_values.IPv4Address.IPAddress
  WifiHardware = Get-WifiHardware
  user = $env:USERNAME


   
  
}



$DiskInventory = Get-DiskInventory

foreach ($property in $DiskInventory.PSObject.Properties) {
    Add-Member -InputObject $systeminfo -MemberType NoteProperty -Name $property.Name -Value $property.Value
}

$Printers = Get-Printers

foreach ($printer in $Printers.PSObject.Properties) {
    
    Add-Member -InputObject $systeminfo -MemberType NoteProperty -Name $printer.name -Value $printer.Value
}





if($output -eq "table" -and $WiFi -eq "yes") { 

                                               $SSID = $Wifi_Values.SSID
                                               $WIFIPASSWORD = $Wifi_Values.PASSWORD
                                               Add-Member -InputObject $systeminfo -MemberType NoteProperty -Name "SSID" -Value $SSID
                                               Add-Member -InputObject $systeminfo -MemberType NoteProperty -Name "Password" -Value $WIFIPASSWORD
                                               $systeminfo | Out-GridView -Title "ComputerInfo"

                        } 


elseif($Output -eq "table" -and $WiFi -eq "no") { 


                        $systeminfo | Out-GridView -Title "ComputerInfo"

                        }

elseif($Output -eq "CMD" -and $WiFi -eq "yes") { 

                                               
                                               $SSID = $Wifi_Values.SSID
                                               $WIFIPASSWORD = $Wifi_Values.PASSWORD
                                               Add-Member -InputObject $systeminfo -MemberType NoteProperty -Name "SSID" -Value $SSID
                                               Add-Member -InputObject $systeminfo -MemberType NoteProperty -Name "Password" -Value $WIFIPASSWORD
                                              
                                                $systeminfo               


                        } 

elseif($Output -eq "CMD" -and $WiFi -eq "no") { 

                        $systeminfo 
 
                        }





