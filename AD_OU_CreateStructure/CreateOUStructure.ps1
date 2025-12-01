#
#GET ALL AFFILIATE CODES FROM ALL OUS in production
function Get-ScriptDirectory {
    Split-Path -Parent $PSCommandPath
}
$scriptPath = Get-ScriptDirectory

$TopLevelOUs = @('IT-Admin', 'Academic','Operations','Staging', 'Disabled-Accounts', 'Security-Groups', 'Campus-Users','Cyber-Labs','.CyberCollege.edu')
    
$AdminSubOUs = @('Infrastructure', 'Network-Admin', 'Security-Admin', 'Staging')
    #loop before the ou name by making T#-OBJECT name as the OU
$AdminobjectOUs = @('Admin-Accounts', 'Servers', 'Workstations', 'Permissions','Roles')
#########################
$skipSubOUs = @('Disabled-Accounts', 'Security-Groups')
#########################
#$tierOUs = @('Academic', 'Operations')
$ObjectSubOUs = @('Service-Accounts', 'Groups', 'Lab-Computers','Testing')


#Consodated list of all 3 letter codes which IAM uses. 
$3LetterCodeCSV = $scriptPath + '\3lettercodes.csv'


Set-Location c:
$dn = (Get-ADDomain).distinguishedname
#=============================================
#ROUND:1
#Create Top Level OUS
#=============================================
Write-host "Creating Tiered OU Structure" -ForegroundColor Green
$topOUCount = $TopLevelOUs.count
$x = 1
foreach ($name in $TopLevelOUs) {
    Write-Progress -Activity "Deploying OU Structure" -Status "Top Level OU Status:" -PercentComplete ($x/$topOUCount*100)
    New-ADOrganizationalUnit -Name $Name -ProtectedFromAccidentalDeletion:$true
    $fulldn = "OU=" + $name + "," + $dn 
    #$toplevelouinfo = Get-ADOrganizationalUnit $fulldn
    #=====================================================================================
    #ROUND:2
    #Create First level Down Sub OUs in Privileged Access, and Provisioned Users
    #=====================================================================================
    if ($name -eq $TopLevelOUs[0]) {

        foreach ($adminsubou in $AdminSubOUs) {
            New-ADOrganizationalUnit -Name $adminsubou -Path $fulldn
            $adminsubfulldn = "OU=" + $adminsubou + "," + $fulldn
                    
            if ($adminsubou -eq "Staging") {                          
            }     
                                 
            else {
                foreach ($AdminobjectOU in $AdminobjectOUs) {
                    #add name together
                    if ($adminsubou -eq 'Infrastructure'){$adminOUPrefix = "INFRA-"}
                    elseif ($adminsubou -eq 'Network-Admin'){$adminOUPrefix = "NET-"}
                    elseif ($adminsubou -eq 'Security-Admin'){$adminOUPrefix = "SEC-"}
                    $adminobjectoucombo = $adminOUPrefix + $adminobjectou

                    New-ADOrganizationalUnit -Name $adminobjectoucombo -Path $adminsubfulldn
                }
            }
        }
    }
    elseif ($skipSubOUs -contains $name) {
        #this skips the creation of the sub containers
    }
    elseif (($name -eq 'Academic') -or ($name -eq 'Operations') -or ($name -eq 'Staging')) {
        $fulldn = "OU=" + $name + "," + $dn 
        $csvlist = @()
        $csvlist = import-csv $3LetterCodeCSV

        foreach ($ou in $csvlist) {
            New-ADOrganizationalUnit -Name ($ou.name) -Path $fulldn -Description ($ou.description)
            $csvdn = "OU=" + $ou.name + "," + $fulldn 
            
            foreach ($ObjectSubOU in $ObjectSubOUs) {
                New-ADOrganizationalUnit -Name $ObjectSubOU -Path $csvdn
                $Objectfulldn = "OU=" + $ObjectSubOU + "," + $csvdn
            }
        }
    }

    elseif (($name -eq 'Campus-Users')) {
        $fulldn = "OU=" + $name + "," + $dn
        $csvlist = @()
        $csvlist = import-csv $3LetterCodeCSV



        foreach ($ou in $csvlist) {
            New-ADOrganizationalUnit -Name ($ou.name) -Path $fulldn -Description ($ou.description)
            $csvdn = "OU=" + $ou.name + "," + $fulldn

        }
        #Create Sub OUs in Campus-Users OU for college provisioning
        New-ADOrganizationalUnit -Name 'Alumni' -Path $fulldn -Description 'Graduated students with limited access'
        New-ADOrganizationalUnit -Name 'Visitors' -Path $fulldn -Description 'Guest accounts and temporary access'
    }
    
    else {}
    $x++
}
    





