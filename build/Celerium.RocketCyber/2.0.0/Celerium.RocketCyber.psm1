#Region '.\Private\ApiCalls\ConvertTo-RocketCyberQueryString.ps1' -1

function ConvertTo-RocketCyberQueryString {
<#
    .SYNOPSIS
        Converts uri filter parameters into a query string

    .DESCRIPTION
        The ConvertTo-RocketCyberQueryString cmdlet converts & formats a hashtable
        of parameters into a url encoded query string that is later appended to
        the resource uri of an API call

        This is an internal helper function that is used by Invoke-RocketCyberRequest

        Conversion rules:
            - $null values are skipped
            - Arrays are sent as repeated key\value pairs (accountId=1&accountId=2)
              which is the format the RocketCyber API uses for multiple values
            - Dates are converted to UTC and formatted as yyyy-MM-ddTHH:mm:ss.fffZ
            - Booleans & switches are sent as lowercase true\false

    .PARAMETER UriFilter
        Hashtable of query string parameters

    .EXAMPLE
        ConvertTo-RocketCyberQueryString -UriFilter @{ pageSize = 10; accountId = 1,2 }

        Returns 'accountId=1&accountId=2&pageSize=10'

    .EXAMPLE
        ConvertTo-RocketCyberQueryString -UriFilter @{ details = $true }

        Returns 'details=true'

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Internal/ConvertTo-RocketCyberQueryString.html
#>

    [CmdletBinding()]
    [Alias('ConvertTo-RCQueryString')]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true)]
        [hashtable]$UriFilter
    )

    begin {

        function ConvertTo-QueryValue {
            param ($Value)

            if ($Value -is [System.Management.Automation.SwitchParameter]) { $Value = $Value.IsPresent }

            if ($Value -is [bool]) { return $Value.ToString().ToLowerInvariant() }

            if ($Value -is [datetime]) {
                return $Value.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ss.fffZ', [System.Globalization.CultureInfo]::InvariantCulture)
            }

            return [System.Convert]::ToString($Value, [System.Globalization.CultureInfo]::InvariantCulture)
        }

    }

    process {

        if (-not $UriFilter -or $UriFilter.Count -eq 0) { return '' }

        $Pairs = foreach ($Key in ($UriFilter.Keys | Sort-Object)) {

            $Value = $UriFilter[$Key]
            if ($null -eq $Value) { continue }

            $EncodedKey = [System.Uri]::EscapeDataString($Key)

            if ($Value -is [System.Collections.IEnumerable] -and $Value -isnot [string] -and $Value -isnot [System.Collections.IDictionary]) {
                foreach ($Item in $Value) {
                    if ($null -ne $Item) { "$EncodedKey=$([System.Uri]::EscapeDataString( (ConvertTo-QueryValue -Value $Item) ))" }
                }
            }
            else {
                "$EncodedKey=$([System.Uri]::EscapeDataString( (ConvertTo-QueryValue -Value $Value) ))"
            }

        }

        return (@($Pairs) -join '&')

    }

    end {}

}
#EndRegion '.\Private\ApiCalls\ConvertTo-RocketCyberQueryString.ps1' 95
#Region '.\Private\ApiCalls\Get-RocketCyberUriParameter.ps1' -1

function Get-RocketCyberUriParameter {
<#
    .SYNOPSIS
        Gets the query string parameters from a public function

    .DESCRIPTION
        The Get-RocketCyberUriParameter cmdlet filters the bound parameters of a public
        function down to only the ones that are sent as query string parameters

        PowerShell common parameters, module parameters (AllResults), and any parameter
        used elsewhere in the request (such as path parameters) are removed

        This is an internal helper function that is used by all public functions

    .PARAMETER BoundParameter
        The $PSBoundParameters hashtable of the calling function

    .PARAMETER Exclude
        Names of parameters that are not query string parameters

    .PARAMETER NameMap
        Hashtable that maps a PowerShell parameter name to the API parameter name

        Parameters without a mapping are sent using their PascalCase name with the first letter
        lowercased (AccountId = accountId). Names that are all uppercase are lowercased (ID = id)

    .EXAMPLE
        Get-RocketCyberUriParameter -BoundParameter $PSBoundParameters -Exclude 'RuleId'

        Returns a hashtable of all bound parameters except common parameters & RuleId

    .EXAMPLE
        Get-RocketCyberUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'MACAddress' = 'macAddress' }

        Returns a hashtable of all bound parameters & sends the MACAddress parameter as macAddress

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Internal/Get-RocketCyberUriParameter.html
#>

    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$BoundParameter,

        [Parameter(Mandatory = $false)]
        [string[]]$Exclude = @(),

        [Parameter(Mandatory = $false)]
        [hashtable]$NameMap = @{}
    )

    begin {

        $ExcludedParameters = @(
            'Debug', 'ErrorAction', 'ErrorVariable', 'InformationAction', 'InformationVariable', 'OutBuffer', 'OutVariable',
            'PipelineVariable', 'ProgressAction', 'Verbose', 'WarningAction', 'WarningVariable', 'WhatIf', 'Confirm',
            'AllResults'
        ) + $Exclude

    }

    process {

        $UriFilter = @{}

        foreach ($Key in $BoundParameter.Keys) {

            if ($ExcludedParameters -contains $Key) { continue }

            $ApiName =  if ($NameMap.ContainsKey($Key))     { $NameMap[$Key] }
                        elseif ($Key -cmatch '^[A-Z]+$')    { $Key.ToLowerInvariant() }
                        else                                { $Key.Substring(0,1).ToLowerInvariant() + $Key.Substring(1) }

            $UriFilter[$ApiName] = $BoundParameter[$Key]

        }

        return $UriFilter

    }

    end {}

}
#EndRegion '.\Private\ApiCalls\Get-RocketCyberUriParameter.ps1' 90
#Region '.\Private\ApiCalls\Invoke-RocketCyberRequest.ps1' -1

function Invoke-RocketCyberRequest {
<#
    .SYNOPSIS
        Makes an API request to the RocketCyber API

    .DESCRIPTION
        The Invoke-RocketCyberRequest cmdlet invokes an API request to the RocketCyber (v3) API

        This is an internal function that is used by all public functions

        The RocketCyber v3 API only supports read-only GET requests. Requests that fail with
        a 429, 502, 503, or 504 status code (or without a status code) are retried up to 3 times

        The full response of the API is returned, paged endpoints return an object with
        the totalCount, currentPage, totalPages, dataCount, & data properties

    .PARAMETER Method
        Defines the type of API method to use

        Allowed values:
        'GET'

    .PARAMETER ResourceURI
        Defines the resource uri (url) path to use when creating the API call

        The path is appended to the base URI defined by Add-RocketCyberBaseURI
        and includes the API version, such as /v3/agents

    .PARAMETER UriFilter
        Hashtable of query string parameters to append to the resource uri

        Arrays are sent as repeated key\value pairs, dates are converted to UTC,
        and booleans & switches are sent as lowercase true\false values

    .PARAMETER Headers
        Hashtable of additional request headers, such as the source-key header of the /v3/reportApi endpoint

        The Authorization header cannot be overwritten & the values of additional headers
        are masked in the debug variable

    .PARAMETER AllResults
        Returns all items from an endpoint by requesting every page of the results

        The data of every page is combined into a single response object

    .EXAMPLE
        Invoke-RocketCyberRequest -Method GET -ResourceURI '/v3/account' -UriFilter @{ accountId = 12345 }

        Invoke a rest method against the defined resource using the provided query parameters

    .EXAMPLE
        Invoke-RocketCyberRequest -ResourceURI '/v3/agents' -UriFilter @{ pageSize = 1000 } -AllResults

        Returns every agent by requesting every page of the results

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Internal/Invoke-RocketCyberRequest.html
#>

    [CmdletBinding()]
    [Alias('Invoke-RCRequest')]
    param (
        [Parameter()]
        [ValidateSet('GET')]
        [string]$Method = 'GET',

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$ResourceURI,

        [Parameter()]
        [hashtable]$UriFilter,

        [Parameter()]
        [hashtable]$Headers,

        [Parameter()]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.MyCommand.Name
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

        $BaseUri = Get-RocketCyberBaseURI -WarningAction SilentlyContinue
        $ApiKey  = Get-RocketCyberAPIKey -AsPlainText -WarningAction SilentlyContinue
        if (-not $BaseUri -or -not $ApiKey) {
            throw "No authentication method or base uri found, please run Add-RocketCyberAPIKey & Add-RocketCyberBaseURI to continue"
        }

        # Windows PowerShell does not always negotiate TLS 1.2 by default
        if ($PSEdition -eq 'Desktop') {
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        }

        $RequestHeaders = @{ 'Accept' = 'application/json' }
        foreach ($Key in $Headers.Keys) { $RequestHeaders[$Key] = $Headers[$Key] }
        $RequestHeaders['Authorization'] = "Bearer $ApiKey"
        $ApiKey = $null

        $ResourceURI = '/' + $ResourceURI.TrimStart('/')

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $AllResponseData    = [System.Collections.Generic.List[object]]::new()
        $LastResponse       = $null
        $MorePages          = $false
        $WasPaged           = $false

        $Filter = @{}
        foreach ($Key in $UriFilter.Keys) { $Filter[$Key] = $UriFilter[$Key] }

        $Page = if ($Filter['page']) { [int]$Filter['page'] } else { 1 }

        do {

            if ($AllResults) { $Filter['page'] = $Page }

            $QueryString    = ConvertTo-RocketCyberQueryString -UriFilter $Filter
            $TargetUri      = $BaseUri + $ResourceURI
            if ($QueryString) { $TargetUri = $TargetUri + '?' + $QueryString }

            $InvokeParams = @{
                Method          = $Method
                Uri             = $TargetUri
                Headers         = $RequestHeaders
                UserAgent       = $RocketCyberModuleUserAgent
                UseBasicParsing = $true
                ErrorAction     = 'Stop'
            }

            # Keeps the API key & the values of additional headers out of the debug variable
            $DebugParams = @{} + $InvokeParams
            $DebugParams.Headers = @{}
            foreach ($Key in $RequestHeaders.Keys) { $DebugParams.Headers[$Key] = if ($Key -eq 'Accept') { $RequestHeaders[$Key] } else { '*******' } }
            $DebugParams.Headers['Authorization'] = 'Bearer *******'
            Set-Variable -Name $ParameterName -Value $DebugParams -Scope Global -Force -Confirm:$false -WhatIf:$false

            $RetryCount = 0
            $RetryMax   = 3
            $Response   = $null

            while ($null -eq $Response) {

                try {
                    $WebResponse    = Invoke-WebRequest @InvokeParams
                    $Bytes          = $WebResponse.RawContentStream.ToArray()
                    $ContentType    = "$($WebResponse.Headers['Content-Type'])"

                    # Windows PowerShell decodes responses without a charset as ISO-8859-1
                    $Content = [System.Text.Encoding]::UTF8.GetString($Bytes)

                    if ($ContentType -match 'json' -or $Content.TrimStart() -match '^[\{\[]') {
                        if ($Content.Trim()) { $Response = $Content | ConvertFrom-Json }

                        # An array with zero or one item is not returned as an array when it is converted from JSON
                        if ($Content.TrimStart().StartsWith('[')) { $Response = @($Response | Where-Object { $null -ne $_ }) }
                    }
                    else { $Response = $Content }

                    if ($null -eq $Response -or ($Response -is [string] -and -not $Response.Trim())) { $Response = [PSCustomObject]@{} }
                }
                catch {

                    $ErrorRecord    = $_
                    $StatusCode     = $null
                    $RetryAfter     = $null

                    if ($ErrorRecord.Exception.Response) {
                        $StatusCode = [int]$ErrorRecord.Exception.Response.StatusCode
                        try {
                            $ResponseHeaders = $ErrorRecord.Exception.Response.Headers
                            if ($ResponseHeaders.GetType().Name -eq 'HttpResponseHeaders') {
                                if ($ResponseHeaders.RetryAfter.Delta) { $RetryAfter = [int]$ResponseHeaders.RetryAfter.Delta.TotalSeconds }
                            }
                            elseif ($ResponseHeaders['Retry-After']) { $RetryAfter = [int]$ResponseHeaders['Retry-After'] }
                        }
                        catch { Write-Verbose "[ $FunctionName ] - Unable to read the Retry-After header" }
                    }

                    # Prefer the error detail returned by the API
                    $Detail = $ErrorRecord.Exception.Message
                    if ($ErrorRecord.ErrorDetails.Message) {
                        try {
                            $ApiError = $ErrorRecord.ErrorDetails.Message | ConvertFrom-Json -ErrorAction Stop
                            if ($ApiError.message)          { $Detail = "$($ApiError.message)" }
                            elseif ($ApiError.error.message){ $Detail = "$($ApiError.error.message)" }
                            elseif ($ApiError.error)        { $Detail = "$($ApiError.error)" }
                            else                            { $Detail = $ErrorRecord.ErrorDetails.Message }
                        }
                        catch { $Detail = $ErrorRecord.ErrorDetails.Message }
                    }

                    $Retryable = ( $null -eq $StatusCode ) -or ( $StatusCode -in 429, 502, 503, 504 )

                    if (-not $Retryable) {
                        Write-Warning 'The [ Invoke_RocketCyberRequest_Parameters & CmdletName_Parameters ] variables can provide extra details'
                        switch ($StatusCode) {
                            401     { throw "Invoke-RocketCyberRequest : [ 401 ] Unauthorized, verify the API key - [ $ResourceURI ]" }
                            403     { throw "Invoke-RocketCyberRequest : [ 403 ] Forbidden, the API key is not allowed to access this resource - [ $ResourceURI ]" }
                            404     { throw "Invoke-RocketCyberRequest : [ 404 ] URI not found - [ $ResourceURI ]" }
                            default { throw "Invoke-RocketCyberRequest : [ $StatusCode ] $Detail - [ $ResourceURI ]" }
                        }
                    }

                    $RetryCount++
                    if ($RetryCount -ge $RetryMax) {
                        throw "Invoke-RocketCyberRequest : Maximum retry attempts reached [ $RetryCount/$RetryMax ] - [ $StatusCode ] $Detail - [ $ResourceURI ]"
                    }

                    $WaitTime = [Math]::Min( [Math]::Pow(2, $RetryCount) + (Get-Random -Minimum 0 -Maximum 5), 60 )
                    if ($RetryAfter) { $WaitTime = [Math]::Min($RetryAfter, 120) }

                    Write-Warning "Invoke-RocketCyberRequest : [ $StatusCode ] Retrying request [ $ResourceURI ] in [ $WaitTime ] seconds - Attempt [ $RetryCount/$RetryMax ]"
                    Start-Sleep -Seconds $WaitTime

                }

            }

            $LastResponse   = $Response
            $MorePages      = $false

            $IsPagedResponse = $Response -is [System.Management.Automation.PSCustomObject] -and $Response.PSObject.Properties['totalPages'] -and $Response.PSObject.Properties['data']

            if ($AllResults -and $IsPagedResponse) {

                $WasPaged   = $true
                $TotalPages = [int]$Response.totalPages
                Write-Verbose "[ $FunctionName ] - Processing page [ $Page ] of [ $TotalPages ]"

                foreach ($Item in @($Response.data)) { if ($null -ne $Item) { $AllResponseData.Add($Item) } }

                if ($Page -lt $TotalPages) {
                    $Page++
                    $MorePages = $true
                }

            }

        } while ($MorePages)

        if ($WasPaged) {
            # The same response layout as a single page, with the data of every page
            return [PSCustomObject]@{
                totalCount  = $AllResponseData.Count
                currentPage = $null
                totalPages  = $null
                dataCount   = $AllResponseData.Count
                data        = $AllResponseData.ToArray()
            }
        }

        return $LastResponse

    }

    end {}

}
#EndRegion '.\Private\ApiCalls\Invoke-RocketCyberRequest.ps1' 269
#Region '.\Private\ApiKeys\Add-RocketCyberAPIKey.ps1' -1

function Add-RocketCyberAPIKey {
<#
    .SYNOPSIS
        Sets the API key used to authenticate all API calls

    .DESCRIPTION
        The Add-RocketCyberAPIKey cmdlet sets the API key which is used to
        authenticate all API calls made to the RocketCyber API

        The API key is stored in memory as a SecureString

        RocketCyber API keys are created in the RocketCyber web interface
            Provider Settings > RocketCyber API

    .PARAMETER ApiKey
        Defines your API key as plain text

        If neither ApiKey nor ApiKeySecureString is defined the cmdlet will prompt
        you to enter the API key which will be stored as a SecureString

    .PARAMETER ApiKeySecureString
        Input a SecureString object containing the API key

    .EXAMPLE
        Add-RocketCyberAPIKey

        Prompts to enter in the API key which will be stored as a SecureString

    .EXAMPLE
        Add-RocketCyberAPIKey -ApiKey '12345'

        Converts the API key to a SecureString and stores it in a global variable

    .EXAMPLE
        '12345' | Add-RocketCyberAPIKey

        The API key is passed in from the pipeline

    .EXAMPLE
        Add-RocketCyberAPIKey -ApiKeySecureString (Read-Host -AsSecureString)

        Stores an existing SecureString object as the API key

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Internal/Add-RocketCyberAPIKey.html
#>

    [CmdletBinding(DefaultParameterSetName = 'AsPlainText')]
    [Alias('Add-RCApiKey', 'Set-RCApiKey', 'Set-RocketCyberAPIKey')]
    Param (
        [Parameter(Mandatory = $false, Position = 0, ValueFromPipeline = $true, ParameterSetName = 'AsPlainText')]
        [AllowEmptyString()]
        [string]$ApiKey,

        [Parameter(Mandatory = $true, ParameterSetName = 'AsSecureString')]
        [ValidateNotNullOrEmpty()]
        [securestring]$ApiKeySecureString
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {

            'AsPlainText'       {
                if ($ApiKey) {
                    $SecureString = ConvertTo-SecureString $ApiKey -AsPlainText -Force
                }
                else {
                    $SecureString = Read-Host -Prompt 'Please enter your API key' -AsSecureString
                }
            }

            'AsSecureString'    { $SecureString = $ApiKeySecureString }

        }

        Set-Variable -Name 'RocketCyberModuleApiKey' -Value $SecureString -Option ReadOnly -Scope Global -Force

    }

    end {}

}
#EndRegion '.\Private\ApiKeys\Add-RocketCyberAPIKey.ps1' 89
#Region '.\Private\ApiKeys\Get-RocketCyberAPIKey.ps1' -1

function Get-RocketCyberAPIKey {
<#
    .SYNOPSIS
        Gets the RocketCyber API key

    .DESCRIPTION
        The Get-RocketCyberAPIKey cmdlet gets the RocketCyber API key from
        the global variable and returns it as a SecureString

    .PARAMETER AsPlainText
        Decrypt and return the API key in plain text

    .EXAMPLE
        Get-RocketCyberAPIKey

        Gets the API key and returns it as a SecureString

    .EXAMPLE
        Get-RocketCyberAPIKey -AsPlainText

        Gets and decrypts the API key from the global variable and
        returns the API key as plain text

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Internal/Get-RocketCyberAPIKey.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    [Alias('Get-RCApiKey')]
    Param (
        [Parameter(Mandatory = $false)]
        [switch]$AsPlainText
    )

    begin {}

    process {

        try {

            if ($RocketCyberModuleApiKey) {

                if ($AsPlainText) {
                    $BSTR = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($RocketCyberModuleApiKey)
                    [System.Runtime.InteropServices.Marshal]::PtrToStringBSTR($BSTR)
                }
                else { $RocketCyberModuleApiKey }

            }
            else { Write-Warning 'The RocketCyber API key is not set. Run Add-RocketCyberAPIKey to set the API key' }

        }
        catch {
            Write-Error $_
        }
        finally {
            if ($BSTR) { [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($BSTR) }
        }

    }

    end {}

}
#EndRegion '.\Private\ApiKeys\Get-RocketCyberAPIKey.ps1' 68
#Region '.\Private\ApiKeys\Remove-RocketCyberAPIKey.ps1' -1

function Remove-RocketCyberAPIKey {
<#
    .SYNOPSIS
        Removes the RocketCyber API key from the global variable

    .DESCRIPTION
        The Remove-RocketCyberAPIKey cmdlet removes the RocketCyber API key
        from the global variable

    .EXAMPLE
        Remove-RocketCyberAPIKey

        Removes the RocketCyber API key from the global variable

    .EXAMPLE
        Remove-RocketCyberAPIKey -WhatIf

        Shows what would happen if the RocketCyber API key was removed

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Internal/Remove-RocketCyberAPIKey.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Destroy', SupportsShouldProcess, ConfirmImpact = 'None')]
    [Alias('Remove-RCApiKey')]
    Param ()

    begin {}

    process {

        if ([bool]$RocketCyberModuleApiKey) {
            if ($PSCmdlet.ShouldProcess('RocketCyberModuleApiKey')) {
                Remove-Variable -Name 'RocketCyberModuleApiKey' -Scope Global -Force -ErrorAction SilentlyContinue
            }
        }
        else { Write-Warning 'The RocketCyber API key variable is not set. Nothing to remove' }

    }

    end {}

}
#EndRegion '.\Private\ApiKeys\Remove-RocketCyberAPIKey.ps1' 47
#Region '.\Private\ApiKeys\Test-RocketCyberAPIKey.ps1' -1

function Test-RocketCyberAPIKey {
<#
    .SYNOPSIS
        Test the RocketCyber API key

    .DESCRIPTION
        The Test-RocketCyberAPIKey cmdlet tests the base URI & API key that
        are defined by the Add-RocketCyberBaseURI & Add-RocketCyberAPIKey cmdlets

        Helpful when needing to validate general functionality or when using
        RMM deployment tools

        The test makes a single GET request to the /v3/account endpoint

        A 200 status code means the base URI & API key are valid. A 401 status code means
        the API key was not accepted

    .PARAMETER BaseUri
        Define the base URI for the RocketCyber API connection
        using RocketCyber's URI or a custom URI

        By default the value used is the one defined by the
        Add-RocketCyberBaseURI function

    .EXAMPLE
        Test-RocketCyberAPIKey

        Tests the base URI & API key that are defined by the
        Add-RocketCyberBaseURI & Add-RocketCyberAPIKey cmdlets

        The default full test uri is:
            https://api-us.rocketcyber.com/v3/account

    .EXAMPLE
        Test-RocketCyberAPIKey -BaseUri https://myapi.gateway.celerium.org

        Tests the defined base URI & the API key that was defined by
        the Add-RocketCyberAPIKey cmdlet

        The full test uri in this example is:
            https://myapi.gateway.celerium.org/v3/account

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Internal/Test-RocketCyberAPIKey.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Test')]
    [Alias('Test-RCApiKey')]
    Param (
        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$BaseUri = $RocketCyberModuleBaseUri
    )

    begin { $ResourceUri = '/v3/account' }

    process {

        $ApiKey = Get-RocketCyberAPIKey -AsPlainText -WarningAction SilentlyContinue

        if ([bool]$BaseUri -eq $false -or [bool]$ApiKey -eq $false) {
            Write-Error "The BaseUri and or API key are not set. Please run the Add-RocketCyberAPIKey & Add-RocketCyberBaseURI cmdlets before running this function"
            return
        }

        $TargetUri = $BaseUri.TrimEnd('/') + $ResourceUri
        Write-Verbose "Testing API key against [ $TargetUri ]"

        # Windows PowerShell does not always negotiate TLS 1.2 by default
        if ($PSEdition -eq 'Desktop') {
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        }

        try {

            $Headers = @{
                'Authorization' = "Bearer $ApiKey"
                'Accept'        = 'application/json'
            }

            $Parameters = @{
                'Method'            = 'GET'
                'Uri'               = $TargetUri
                'Headers'           = $Headers
                'UserAgent'         = $RocketCyberModuleUserAgent
                'UseBasicParsing'   = $true
            }

            $RestOutput = Invoke-WebRequest @Parameters -ErrorAction Stop

        }
        catch {

            # Windows PowerShell exposes StatusDescription, PowerShell Core exposes ReasonPhrase
            $Description = if ($PSEdition -eq 'Desktop') { $_.Exception.Response.StatusDescription } else { $_.Exception.Response.ReasonPhrase }

            [PSCustomObject]@{
                Method              = 'GET'
                StatusCode          = [int]$_.Exception.Response.StatusCode
                StatusDescription   = $Description
                Message             = $_.Exception.Message
                URI                 = $TargetUri
            }

        }
        finally {
            $Headers    = $null
            $Parameters = $null
            $ApiKey     = $null
        }

        if ($RestOutput) {

            [PSCustomObject]@{
                StatusCode          = [int]$RestOutput.StatusCode
                StatusDescription   = $RestOutput.StatusDescription
                URI                 = $TargetUri
            }

        }

    }

    end {}

}
#EndRegion '.\Private\ApiKeys\Test-RocketCyberAPIKey.ps1' 130
#Region '.\Private\BaseUri\Add-RocketCyberBaseURI.ps1' -1

function Add-RocketCyberBaseURI {
<#
    .SYNOPSIS
        Sets the base URI for the RocketCyber API connection

    .DESCRIPTION
        The Add-RocketCyberBaseURI cmdlet sets the base URI which is used
        to construct the full URI for all API calls

        Only the scheme and host of the URL are kept, the API version & paths such as
        /v3/agents are added by each function. This means an older base URI
        such as https://api-us.rocketcyber.com/v3 is also accepted

    .PARAMETER BaseURI
        Sets the base URI for the RocketCyber API connection

        The URL must use https

        Default value: https://api-us.rocketcyber.com

    .PARAMETER DataCenter
        Defines the data center to use, which sets a predefined base URI

        Allowed values:
        'US', 'EU'

        US = https://api-us.rocketcyber.com
        EU = https://api-eu.rocketcyber.com

    .EXAMPLE
        Add-RocketCyberBaseURI

        The base URI will use https://api-us.rocketcyber.com which is RocketCyber's default URI

    .EXAMPLE
        Add-RocketCyberBaseURI -DataCenter EU

        The base URI will use https://api-eu.rocketcyber.com which is RocketCyber's Europe URI

    .EXAMPLE
        'https://myapi.gateway.celerium.org' | Add-RocketCyberBaseURI

        The base URI is passed in from the pipeline and will use https://myapi.gateway.celerium.org

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Internal/Add-RocketCyberBaseURI.html
#>

    [CmdletBinding(DefaultParameterSetName = 'CustomUri')]
    [Alias('Add-RCBaseUri', 'Set-RCBaseUri', 'Set-RocketCyberBaseURI')]
    Param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true, Position = 0, ParameterSetName = 'CustomUri')]
        [ValidateNotNullOrEmpty()]
        [string]$BaseURI = 'https://api-us.rocketcyber.com',

        [Parameter(Mandatory = $true, ParameterSetName = 'DataCenter')]
        [ValidateSet('US', 'EU')]
        [string]$DataCenter
    )

    begin {}

    process {

        if ($PSCmdlet.ParameterSetName -eq 'DataCenter') {
            switch ($DataCenter) {
                'US' { $BaseURI = 'https://api-us.rocketcyber.com' }
                'EU' { $BaseURI = 'https://api-eu.rocketcyber.com' }
            }
        }

        $ParsedUri = $null
        if (-not [System.Uri]::TryCreate($BaseURI.Trim(), [System.UriKind]::Absolute, [ref]$ParsedUri) -or $ParsedUri.Scheme -ne 'https') {
            throw "The base URI [ $BaseURI ] is not valid, it must be an absolute https url such as https://api-us.rocketcyber.com"
        }

        $NormalizedUri = $ParsedUri.GetLeftPart([System.UriPartial]::Authority)

        Write-Verbose "Using URI: [ $NormalizedUri ]"
        Set-Variable -Name 'RocketCyberModuleBaseUri' -Value $NormalizedUri -Option ReadOnly -Scope Global -Force

    }

    end {}

}
#EndRegion '.\Private\BaseUri\Add-RocketCyberBaseURI.ps1' 90
#Region '.\Private\BaseUri\Get-RocketCyberBaseURI.ps1' -1

function Get-RocketCyberBaseURI {
<#
    .SYNOPSIS
        Shows the RocketCyber base URI

    .DESCRIPTION
        The Get-RocketCyberBaseURI cmdlet shows the RocketCyber base URI from
        the global variable

    .EXAMPLE
        Get-RocketCyberBaseURI

        Shows the RocketCyber base URI value defined in the global variable

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Internal/Get-RocketCyberBaseURI.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    [Alias('Get-RCBaseUri')]
    Param ()

    begin {}

    process {

        if ([bool]$RocketCyberModuleBaseUri) { $RocketCyberModuleBaseUri }
        else { Write-Warning 'The RocketCyber base URI is not set. Run Add-RocketCyberBaseURI to set the base URI' }

    }

    end {}

}
#EndRegion '.\Private\BaseUri\Get-RocketCyberBaseURI.ps1' 38
#Region '.\Private\BaseUri\Remove-RocketCyberBaseURI.ps1' -1

function Remove-RocketCyberBaseURI {
<#
    .SYNOPSIS
        Removes the RocketCyber base URI global variable

    .DESCRIPTION
        The Remove-RocketCyberBaseURI cmdlet removes the RocketCyber base URI from
        the global variable

    .EXAMPLE
        Remove-RocketCyberBaseURI

        Removes the RocketCyber base URI value from the global variable

    .EXAMPLE
        Remove-RocketCyberBaseURI -WhatIf

        Shows what would happen if the RocketCyber base URI was removed

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Internal/Remove-RocketCyberBaseURI.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Destroy', SupportsShouldProcess, ConfirmImpact = 'None')]
    [Alias('Remove-RCBaseUri')]
    Param ()

    begin {}

    process {

        if ([bool]$RocketCyberModuleBaseUri) {
            if ($PSCmdlet.ShouldProcess('RocketCyberModuleBaseUri')) {
                Remove-Variable -Name 'RocketCyberModuleBaseUri' -Scope Global -Force -ErrorAction SilentlyContinue
            }
        }
        else { Write-Warning 'The RocketCyber base URI variable is not set. Nothing to remove' }

    }

    end {}

}
#EndRegion '.\Private\BaseUri\Remove-RocketCyberBaseURI.ps1' 47
#Region '.\Private\ModuleSettings\Export-RocketCyberModuleSettings.ps1' -1

function Export-RocketCyberModuleSettings {
<#
    .SYNOPSIS
        Exports the RocketCyber BaseURI & API key information to file

    .DESCRIPTION
        The Export-RocketCyberModuleSettings cmdlet exports the RocketCyber BaseURI & API key information to file

        Making use of PowerShell's System.Security.SecureString type, exporting module settings encrypts your API key in a format
        that can only be unencrypted with the your Windows account as this encryption is tied to your user principal
        This means that you cannot copy your configuration file to another computer or user account and expect it to work

        On Linux & macOS the SecureString is NOT encrypted, it is recommended to use the ROCKETCYBER_BASE_URI
        & ROCKETCYBER_API_KEY environment variables or a secret store instead

    .PARAMETER RocketCyberConfigPath
        Define the location to store the RocketCyber configuration file

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.RocketCyber

    .PARAMETER RocketCyberConfigFile
        Define the name of the RocketCyber configuration file

        By default the configuration file is named:
            config.psd1

    .EXAMPLE
        Export-RocketCyberModuleSettings

        Validates that the BaseURI & API key are set then exports their values
        to the current user's RocketCyber configuration file located at:
            $env:USERPROFILE\Celerium.RocketCyber\config.psd1

    .EXAMPLE
        Export-RocketCyberModuleSettings -RocketCyberConfigPath C:\Celerium.RocketCyber -RocketCyberConfigFile MyConfig.psd1

        Validates that the BaseURI & API key are set then exports their values
        to the current user's RocketCyber configuration file located at:
            C:\Celerium.RocketCyber\MyConfig.psd1

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Internal/Export-RocketCyberModuleSettings.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Set')]
    [Alias('Export-RCModuleSettings')]
    Param (
        [Parameter()]
        [Alias('RocketCyberConfPath')]
        [string]$RocketCyberConfigPath = $(Join-Path -Path $home -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') {"Celerium.RocketCyber"}else{".Celerium.RocketCyber"}) ),

        [Parameter()]
        [Alias('RocketCyberConfFile')]
        [string]$RocketCyberConfigFile = 'config.psd1'
    )

    begin {}

    process {

        if ($IsWindows -or $PSEdition -eq 'Desktop') {
            Write-Verbose "Secrets are stored using the Windows Data Protection API (DPAPI)"
        }
        else {
            Write-Warning "DPAPI provides user context encryption in Windows but NOT in other operating systems like Linux or UNIX. It is recommended to use the ROCKETCYBER_BASE_URI & ROCKETCYBER_API_KEY environment variables or a more secure & cross-platform storage method"
        }

        $RocketCyberConfig = Join-Path -Path $RocketCyberConfigPath -ChildPath $RocketCyberConfigFile

        $GlobalModuleVariables = @('RocketCyberModuleBaseUri', 'RocketCyberModuleApiKey')

        $MissingVariables = foreach ($GlobalVariable in $GlobalModuleVariables) {
            if (-not (Get-Variable -Name $GlobalVariable -ErrorAction SilentlyContinue)) { $GlobalVariable }
        }

        if ($MissingVariables) {
            throw "Failed to export RocketCyber Module settings, the required module variables [ $($MissingVariables -join ', ') ] are not set"
        }

        $SecureString = $RocketCyberModuleApiKey | ConvertFrom-SecureString

        if ($IsWindows -or $PSEdition -eq 'Desktop') {
            New-Item -Path $RocketCyberConfigPath -ItemType Directory -Force | ForEach-Object { $_.Attributes = $_.Attributes -bor "Hidden" }
        }
        else {
            New-Item -Path $RocketCyberConfigPath -ItemType Directory -Force > $null
        }

@"
@{
    RocketCyberModuleBaseUri    = '$($RocketCyberModuleBaseUri -replace "'","''")'
    RocketCyberModuleApiKey     = '$SecureString'
}
"@ | Out-File -FilePath $RocketCyberConfig -Force

    }

    end {}

}
#EndRegion '.\Private\ModuleSettings\Export-RocketCyberModuleSettings.ps1' 105
#Region '.\Private\ModuleSettings\Get-RocketCyberModuleSettings.ps1' -1

function Get-RocketCyberModuleSettings {
<#
    .SYNOPSIS
        Gets the saved RocketCyber configuration settings

    .DESCRIPTION
        The Get-RocketCyberModuleSettings cmdlet gets the saved RocketCyber configuration settings
        from the local system

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.RocketCyber

    .PARAMETER RocketCyberConfigPath
        Define the location to store the RocketCyber configuration file

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.RocketCyber

    .PARAMETER RocketCyberConfigFile
        Define the name of the RocketCyber configuration file

        By default the configuration file is named:
            config.psd1

    .PARAMETER OpenConfigFile
        Opens the RocketCyber configuration file

    .EXAMPLE
        Get-RocketCyberModuleSettings

        Gets the contents of the configuration file that was created with the
        Export-RocketCyberModuleSettings

        The default location of the RocketCyber configuration file is:
            $env:USERPROFILE\Celerium.RocketCyber\config.psd1

    .EXAMPLE
        Get-RocketCyberModuleSettings -RocketCyberConfigPath C:\Celerium.RocketCyber -RocketCyberConfigFile MyConfig.psd1 -OpenConfigFile

        Opens the configuration file from the defined location in the default editor

        The location of the RocketCyber configuration file in this example is:
            C:\Celerium.RocketCyber\MyConfig.psd1

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Internal/Get-RocketCyberModuleSettings.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    [Alias('Get-RCModuleSettings')]
    Param (
        [Parameter()]
        [Alias('RocketCyberConfPath')]
        [string]$RocketCyberConfigPath = $(Join-Path -Path $home -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') {"Celerium.RocketCyber"}else{".Celerium.RocketCyber"}) ),

        [Parameter()]
        [Alias('RocketCyberConfFile')]
        [string]$RocketCyberConfigFile = 'config.psd1',

        [Parameter()]
        [Alias('OpenConfFile')]
        [switch]$OpenConfigFile
    )

    begin {
        $RocketCyberConfig = Join-Path -Path $RocketCyberConfigPath -ChildPath $RocketCyberConfigFile
    }

    process {

        if (Test-Path -Path $RocketCyberConfig) {

            if ($OpenConfigFile) {
                Invoke-Item -Path $RocketCyberConfig
            }
            else {
                Import-PowerShellDataFile -Path $RocketCyberConfig
            }

        }
        else {
            Write-Verbose "No configuration file found at [ $RocketCyberConfig ]"
        }

    }

    end {}

}
#EndRegion '.\Private\ModuleSettings\Get-RocketCyberModuleSettings.ps1' 93
#Region '.\Private\ModuleSettings\Import-RocketCyberModuleSettings.ps1' -1

function Import-RocketCyberModuleSettings {
<#
    .SYNOPSIS
        Imports the RocketCyber BaseURI & API key information to the current session

    .DESCRIPTION
        The Import-RocketCyberModuleSettings cmdlet imports the RocketCyber BaseURI & API key
        information stored in the RocketCyber configuration file to the users current session

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.RocketCyber

        When no configuration file exists the default base URI (https://api-us.rocketcyber.com) is used

        The ROCKETCYBER_BASE_URI & ROCKETCYBER_API_KEY environment variables are also supported
        and take precedence over the values stored in the configuration file

    .PARAMETER RocketCyberConfigPath
        Define the location to store the RocketCyber configuration file

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.RocketCyber

    .PARAMETER RocketCyberConfigFile
        Define the name of the RocketCyber configuration file

        By default the configuration file is named:
            config.psd1

    .EXAMPLE
        Import-RocketCyberModuleSettings

        Validates that the configuration file created with the Export-RocketCyberModuleSettings cmdlet exists
        then imports the stored data into the current users session

        The default location of the RocketCyber configuration file is:
            $env:USERPROFILE\Celerium.RocketCyber\config.psd1

    .EXAMPLE
        Import-RocketCyberModuleSettings -RocketCyberConfigPath C:\Celerium.RocketCyber -RocketCyberConfigFile MyConfig.psd1

        Validates that the configuration file created with the Export-RocketCyberModuleSettings cmdlet exists
        then imports the stored data into the current users session

        The location of the RocketCyber configuration file in this example is:
            C:\Celerium.RocketCyber\MyConfig.psd1

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Internal/Import-RocketCyberModuleSettings.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Set')]
    [Alias('Import-RCModuleSettings')]
    Param (
        [Parameter()]
        [Alias('RocketCyberConfPath')]
        [string]$RocketCyberConfigPath = $(Join-Path -Path $home -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') {"Celerium.RocketCyber"}else{".Celerium.RocketCyber"}) ),

        [Parameter()]
        [Alias('RocketCyberConfFile')]
        [string]$RocketCyberConfigFile = 'config.psd1'
    )

    begin {

        $RocketCyberConfig = Join-Path -Path $RocketCyberConfigPath -ChildPath $RocketCyberConfigFile

        $ModuleVersion = if ($MyInvocation.MyCommand.Version) { $MyInvocation.MyCommand.Version.ToString() } else { '2.0.0' }

        switch ($PSVersionTable.PSEdition){
            'Core'      { $UserAgent = "Celerium.RocketCyber/$ModuleVersion - PowerShell/$($PSVersionTable.PSVersion) ($($PSVersionTable.Platform) $($PSVersionTable.OS))" }
            'Desktop'   { $UserAgent = "Celerium.RocketCyber/$ModuleVersion - WindowsPowerShell/$($PSVersionTable.PSVersion) ($($PSVersionTable.BuildVersion))" }
            default     { $UserAgent = "Celerium.RocketCyber/$ModuleVersion - PowerShell/$($PSVersionTable.PSVersion)" }
        }

    }

    process {

        Set-Variable -Name 'RocketCyberModuleUserAgent' -Value $UserAgent -Scope Global -Force

        if (Test-Path -Path $RocketCyberConfig) {

            try {
                $TempConfig = Import-PowerShellDataFile -Path $RocketCyberConfig -ErrorAction Stop

                # Sent to the function to normalize the base URI, such as an older https://api-us.rocketcyber.com/v3 value
                if ($TempConfig.RocketCyberModuleBaseUri) { Add-RocketCyberBaseURI -BaseURI $TempConfig.RocketCyberModuleBaseUri }
                else { Add-RocketCyberBaseURI }

                if ($TempConfig.RocketCyberModuleApiKey) {
                    $ApiKey = ConvertTo-SecureString $TempConfig.RocketCyberModuleApiKey
                    Set-Variable -Name 'RocketCyberModuleApiKey' -Value $ApiKey -Option ReadOnly -Scope Global -Force
                }

                Write-Verbose "The Celerium.RocketCyber Module configuration loaded successfully from [ $RocketCyberConfig ]"
            }
            catch {
                Write-Warning "The Celerium.RocketCyber Module configuration at [ $RocketCyberConfig ] could not be loaded - $($_.Exception.Message)"
            }
            finally {
                Remove-Variable -Name 'TempConfig' -ErrorAction SilentlyContinue
            }

        }
        else {
            Write-Verbose "No configuration file found at [ $RocketCyberConfig ] run Add-RocketCyberAPIKey & Add-RocketCyberBaseURI to get started"

            Add-RocketCyberBaseURI
        }

        # Environment variables take precedence & are the recommended method for CI\CD, Linux, & macOS
        if ($env:ROCKETCYBER_BASE_URI) {
            try { Add-RocketCyberBaseURI -BaseURI $env:ROCKETCYBER_BASE_URI }
            catch { Write-Warning "The ROCKETCYBER_BASE_URI environment variable is not valid - $($_.Exception.Message)" }
        }

        if ($env:ROCKETCYBER_API_KEY) {
            Add-RocketCyberAPIKey -ApiKey $env:ROCKETCYBER_API_KEY
        }

    }

    end {}

}
#EndRegion '.\Private\ModuleSettings\Import-RocketCyberModuleSettings.ps1' 130
#Region '.\Private\ModuleSettings\Initialize-RocketCyberModuleSettings.ps1' -1

#Used to auto load either baseline settings or saved configurations when the module is imported
Import-RocketCyberModuleSettings -Verbose:$false
#EndRegion '.\Private\ModuleSettings\Initialize-RocketCyberModuleSettings.ps1' 3
#Region '.\Private\ModuleSettings\Remove-RocketCyberModuleSettings.ps1' -1

function Remove-RocketCyberModuleSettings {
<#
    .SYNOPSIS
        Removes the stored RocketCyber configuration folder

    .DESCRIPTION
        The Remove-RocketCyberModuleSettings cmdlet removes the RocketCyber folder and its files
        This cmdlet also has the option to remove sensitive RocketCyber variables as well

        By default configuration files are stored in the following location and will be removed:
            $env:USERPROFILE\Celerium.RocketCyber

    .PARAMETER RocketCyberConfigPath
        Define the location of the RocketCyber configuration folder

        By default the configuration folder is located at:
            $env:USERPROFILE\Celerium.RocketCyber

    .PARAMETER AndVariables
        Define if sensitive RocketCyber variables should be removed as well

        By default the variables are not removed

    .EXAMPLE
        Remove-RocketCyberModuleSettings

        Checks to see if the default configuration folder exists and removes it if it does

        The default location of the RocketCyber configuration folder is:
            $env:USERPROFILE\Celerium.RocketCyber

    .EXAMPLE
        Remove-RocketCyberModuleSettings -RocketCyberConfigPath C:\Celerium.RocketCyber -AndVariables

        Checks to see if the defined configuration folder exists and removes it if it does
        If sensitive RocketCyber variables exist then they are removed as well

        The location of the RocketCyber configuration folder in this example is:
            C:\Celerium.RocketCyber

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Internal/Remove-RocketCyberModuleSettings.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Destroy', SupportsShouldProcess, ConfirmImpact = 'None')]
    [Alias('Remove-RCModuleSettings')]
    Param (
        [Parameter()]
        [Alias('RocketCyberConfPath')]
        [string]$RocketCyberConfigPath = $(Join-Path -Path $home -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') {"Celerium.RocketCyber"}else{".Celerium.RocketCyber"}) ),

        [Parameter()]
        [switch]$AndVariables
    )

    begin {}

    process {

        if (Test-Path -Path $RocketCyberConfigPath) {

            Remove-Item -Path $RocketCyberConfigPath -Recurse -Force -WhatIf:$WhatIfPreference

            if ($AndVariables) {
                Remove-RocketCyberAPIKey -WhatIf:$WhatIfPreference
                Remove-RocketCyberBaseURI -WhatIf:$WhatIfPreference
            }

            if ($WhatIfPreference -eq $false) {

                if (-not (Test-Path -Path $RocketCyberConfigPath)) {
                    Write-Output "The Celerium.RocketCyber configuration folder has been removed successfully from [ $RocketCyberConfigPath ]"
                }
                else {
                    Write-Error "The Celerium.RocketCyber configuration folder could not be removed from [ $RocketCyberConfigPath ]"
                }

            }

        }
        else {
            Write-Warning "No configuration folder found at [ $RocketCyberConfigPath ]"
        }

    }

    end {}

}
#EndRegion '.\Private\ModuleSettings\Remove-RocketCyberModuleSettings.ps1' 93
#Region '.\Public\Account\Get-RocketCyberAccount.ps1' -1

function Get-RocketCyberAccount {
<#
    .SYNOPSIS
        Gets account information from the RocketCyber API

    .DESCRIPTION
        The Get-RocketCyberAccount cmdlet gets account information for all
        accounts or for a given account ID from the RocketCyber API

        The Get-RocketCyberAccount cmdlet invokes the GET method of the /v3/account endpoint

    .PARAMETER AccountId
        The account ID to pull data for

        If not provided, data will be pulled for all accounts
        accessible by the API key

    .PARAMETER Details
        Should additional details for each sub-account be displayed
        in the return data

    .EXAMPLE
        Get-RocketCyberAccount

        Account data will be retrieved from all accounts accessible
        by the API key

    .EXAMPLE
        Get-RocketCyberAccount -AccountId 12345

        Account data will be retrieved for the account with the AccountId 12345

    .EXAMPLE
        12345 | Get-RocketCyberAccount -Details

        Account data, including the details of each sub-account, will be retrieved
        for the account with the AccountId 12345

    .NOTES
        Endpoint : GET /v3/account

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Account/Get-RocketCyberAccount.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    [Alias('Get-RCAccount')]
    Param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true)]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64]$AccountId,

        [Parameter(Mandatory = $false)]
        [switch]$Details
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceURI = '/v3/account'
            UriFilter   = Get-RocketCyberUriParameter -BoundParameter $PSBoundParameters
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-RocketCyberRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Account\Get-RocketCyberAccount.ps1' 83
#Region '.\Public\Agents\Get-RocketCyberAgent.ps1' -1

function Get-RocketCyberAgent {
<#
    .SYNOPSIS
        Gets RocketCyber agents from an account

    .DESCRIPTION
        The Get-RocketCyberAgent cmdlet gets all the device information
        for all devices associated to the account ID provided

        The Get-RocketCyberAgent cmdlet invokes the GET method of the /v3/agents endpoint

    .PARAMETER AccountId
        The account ID associated to the device

        If not provided, data will be pulled for all accounts
        accessible by the API key

        Multiple comma separated values can be inputted

    .PARAMETER ID
        The agent ID

        Multiple comma separated values can be inputted

    .PARAMETER Hostname
        The device hostname

        Multiple comma separated values can be inputted

    .PARAMETER IP
        The IP address tied to the device

        Multiple comma separated values can be inputted

    .PARAMETER Created
        The date range for when agents were created

        Both the start and end dates are optional, but at least one is
        required to use this parameter

        Cannot be used with the StartDate & EndDate parameters

        Start UTC Time | End UTC Time

        Example:
            2022-05-09T00:33:38.245Z|2022-05-10T23:59:38.245Z
            2022-05-09T00:33:38.245Z|
                                    |2022-05-10T23:59:38.245Z

    .PARAMETER StartDate
        The friendly start date for when agents were created

        Both the start and end dates are optional, but at least one is
        required to use this parameter

        Cannot be used with the Created parameter

        Date needs to be inputted as yyyy-mm-dd hh:mm:ss

    .PARAMETER EndDate
        The friendly end date for when agents were created

        Both the start and end dates are optional, but at least one is
        required to use this parameter

        Cannot be used with the Created parameter

        Date needs to be inputted as yyyy-mm-dd hh:mm:ss

    .PARAMETER OS
        The OS used by the device

        As of 2023-03 using * does not appear to work correctly

        Example:
            Windows*
            Windows

    .PARAMETER Version
        The agent version

        As of 2023-03 this filter appears not to work correctly

        Example:
            Server 2019

    .PARAMETER Connectivity
        The connectivity status of the agent

        Multiple comma separated values can be inputted

        Allowed values:
            'online', 'offline', 'isolated'

    .PARAMETER Config
        Includes the config object in the response

    .PARAMETER Page
        The target page of data

        This is used with the PageSize parameter to determine how many
        and which items to return

        Default value: 1

    .PARAMETER PageSize
        The number of items to return from the data set

        Default value: 1000

    .PARAMETER Sort
        The sort order for the items queried

        Not all values can be sorted

        Multiple comma separated values can be inputted

        Example:
            hostname:asc
            accountId:desc

    .PARAMETER AllResults
        Returns all items from an endpoint by requesting every page of the results

    .EXAMPLE
        Get-RocketCyberAgent

        Gets the first 1000 agents from all accounts accessible
        by the API key

    .EXAMPLE
        Get-RocketCyberAgent -AccountId 12345

        Gets the first 1000 agents from account 12345

    .EXAMPLE
        Get-RocketCyberAgent -ID 'e9487ac5443c1b514f8f2c7ca256bb46'

        Gets the agent with the defined ID

    .EXAMPLE
        Get-RocketCyberAgent -AccountId 12345 -Sort hostname:asc

        Gets the first 1000 agents from account 12345

        Data is sorted by hostname and returned in ascending order

    .EXAMPLE
        Get-RocketCyberAgent -AccountId 12345 -Connectivity offline,isolated -AllResults

        Gets every agent from account 12345 that is either offline or isolated

    .NOTES
        Endpoint : GET /v3/agents

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Agents/Get-RocketCyberAgent.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    [Alias('Get-RCAgent')]
    Param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true)]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64[]]$AccountId,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string[]]$ID,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string[]]$Hostname,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string[]]$IP,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [ValidateNotNullOrEmpty()]
        [string]$Created,

        [Parameter(Mandatory = $false, ParameterSetName = 'IndexByCustomTime')]
        [ValidateNotNullOrEmpty()]
        [datetime]$StartDate,

        [Parameter(Mandatory = $false, ParameterSetName = 'IndexByCustomTime')]
        [ValidateNotNullOrEmpty()]
        [datetime]$EndDate,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$OS,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$Version,

        [Parameter(Mandatory = $false)]
        [ValidateSet('online', 'offline', 'isolated')]
        [string[]]$Connectivity,

        [Parameter(Mandatory = $false)]
        [switch]$Config,

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$Page,

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, 1000)]
        [int]$PageSize,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string[]]$Sort,

        [Parameter(Mandatory = $false)]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $UriParameters = Get-RocketCyberUriParameter -BoundParameter $PSBoundParameters -Exclude 'StartDate', 'EndDate'

        if ($PSCmdlet.ParameterSetName -eq 'IndexByCustomTime') {

            $StartTime  = if ($PSBoundParameters.ContainsKey('StartDate')) { $StartDate.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ss.fffZ', [System.Globalization.CultureInfo]::InvariantCulture) } else { '' }
            $EndTime    = if ($PSBoundParameters.ContainsKey('EndDate'))   { $EndDate.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ss.fffZ', [System.Globalization.CultureInfo]::InvariantCulture) } else { '' }

            Write-Verbose "Converting [ $StartDate | $EndDate ] to [ $StartTime|$EndTime ]"
            $UriParameters['created'] = $StartTime + '|' + $EndTime

        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceURI = '/v3/agents'
            UriFilter   = $UriParameters
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-RocketCyberRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Agents\Get-RocketCyberAgent.ps1' 261
#Region '.\Public\Apps\Get-RocketCyberApp.ps1' -1

function Get-RocketCyberApp {
<#
    .SYNOPSIS
        Gets an accounts apps from the RocketCyber API

    .DESCRIPTION
        The Get-RocketCyberApp cmdlet gets an accounts apps
        from the RocketCyber API

        Can be used with the Get-RocketCyberEvent cmdlet

        The Get-RocketCyberApp cmdlet invokes the GET method of the /v3/apps endpoint

    .PARAMETER AccountId
        The account ID to pull data for

        If not provided, data will be pulled for all accounts
        accessible by the API key

    .PARAMETER Status
        The type of apps to request

        Allowed values:
            'active', 'inactive'

        Default value: 'active'

    .PARAMETER Sort
        The apps will be sorted based on this property

        Allowed values:
            'id', 'name'

        Default value: 'id'

    .PARAMETER Order
        The order of the sort, used with the Sort parameter

        Allowed values:
            'asc', 'desc'

        Default value: 'asc'

    .EXAMPLE
        Get-RocketCyberApp

        Gets active apps from accounts accessible
        by the API key

    .EXAMPLE
        Get-RocketCyberApp -AccountId 12345

        Gets active apps from account 12345

    .EXAMPLE
        Get-RocketCyberApp -AccountId 12345 -Status inactive -Sort name -Order desc

        Gets inactive apps from account 12345 sorted by name in descending order

    .NOTES
        Endpoint : GET /v3/apps

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Apps/Get-RocketCyberApp.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    [Alias('Get-RCApp')]
    Param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true)]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64]$AccountId,

        [Parameter(Mandatory = $false)]
        [ValidateSet('active', 'inactive')]
        [string]$Status,

        [Parameter(Mandatory = $false)]
        [ValidateSet('id', 'name')]
        [string]$Sort,

        [Parameter(Mandatory = $false)]
        [ValidateSet('asc', 'desc')]
        [string]$Order
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceURI = '/v3/apps'
            UriFilter   = Get-RocketCyberUriParameter -BoundParameter $PSBoundParameters
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-RocketCyberRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Apps\Get-RocketCyberApp.ps1' 113
#Region '.\Public\Defender\Get-RocketCyberDefender.ps1' -1

function Get-RocketCyberDefender {
<#
    .SYNOPSIS
        Gets defender information from the RocketCyber API

    .DESCRIPTION
        The Get-RocketCyberDefender cmdlet gets an accounts defender information
        from the RocketCyber API

        This includes various health & risk values

        The Get-RocketCyberDefender cmdlet invokes the GET method of the /v3/defender endpoint

    .PARAMETER AccountId
        The account ID to pull data for

        If not provided, data will be pulled for all accounts
        accessible by the API key

    .EXAMPLE
        Get-RocketCyberDefender

        Gets defender information from all accounts accessible
        by the API key

    .EXAMPLE
        Get-RocketCyberDefender -AccountId 12345

        Gets defender information from account 12345

    .NOTES
        Endpoint : GET /v3/defender

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Defender/Get-RocketCyberDefender.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    [Alias('Get-RCDefender')]
    Param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true)]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64]$AccountId
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceURI = '/v3/defender'
            UriFilter   = Get-RocketCyberUriParameter -BoundParameter $PSBoundParameters
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-RocketCyberRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Defender\Get-RocketCyberDefender.ps1' 72
#Region '.\Public\Events\Get-RocketCyberEvent.ps1' -1

function Get-RocketCyberEvent {
<#
    .SYNOPSIS
        Gets app event information from the RocketCyber API

    .DESCRIPTION
        The Get-RocketCyberEvent cmdlet gets app event information for
        events associated to all or a defined account ID

        Use the Get-RocketCyberApp cmdlet to get app IDs

        Parameter set [ IndexByEvent ] - The Get-RocketCyberEvent cmdlet invokes the GET method of the /v3/events endpoint

        Parameter set [ IndexByEventSummary ] - The Get-RocketCyberEvent cmdlet invokes the GET method of the /v3/events/summary endpoint

    .PARAMETER AppId
        The app ID

    .PARAMETER Verdict
        The verdict of the event

        Multiple comma separated values can be inputted

        Allowed values:
            'informational', 'suspicious', 'malicious'

    .PARAMETER AccountId
        The account ID associated to the event

        If not provided, data will be pulled for all accounts
        accessible by the API key

        Multiple comma separated values can be inputted

    .PARAMETER UserId
        The RocketCyber user ID, when defined timezone conversions are performed

    .PARAMETER DeviceId
        The device ID associated to the event

    .PARAMETER EventSummary
        Shows a summary of events for each app

        AccountId cannot be an array when using this parameter

    .PARAMETER Details
        This parameter allows users to target specific attributes within the details object

        This requires you to define the attribute path (period separated) and the expected value

        The value can include wildcards (*)

        Example: (AppId 7)
            attributes.direction:outbound

    .PARAMETER Dates
        The date range for event detections

        Both the start and end dates are optional, but at least one is
        required to use this parameter

        Start Time | End Time

        Example:
            2022-05-09|2022-05-10
            2022-05-09|
                      |2022-05-10

    .PARAMETER Config
        Includes the config object in the response

    .PARAMETER Page
        The target page of data

        This is used with the PageSize parameter to determine how many
        and which items to return

        Default value: 1

    .PARAMETER PageSize
        The number of items to return from the data set

        Default value: 1000

    .PARAMETER Sort
        The sort order for the items queried

        Not all values can be sorted

        Multiple comma separated values can be inputted

        Example:
            verdict:asc
            dates:desc

    .PARAMETER AllResults
        Returns all items from an endpoint by requesting every page of the results

    .EXAMPLE
        Get-RocketCyberEvent -AppId 7

        Gets the first 1000 AppId 7 events from all accounts accessible
        by the API key

    .EXAMPLE
        Get-RocketCyberEvent -AccountId 12345 -AppId 7

        Gets the first 1000 AppId 7 events from account 12345

    .EXAMPLE
        Get-RocketCyberEvent -AppId 7 -Sort dates:desc

        Gets the first 1000 AppId 7 events and the data set is sorted
        by dates in descending order

    .EXAMPLE
        Get-RocketCyberEvent -AppId 7 -Verdict suspicious -AllResults

        Gets every suspicious AppId 7 event

    .EXAMPLE
        Get-RocketCyberEvent -EventSummary -AccountId 12345

        Gets a summary of the events of each app from account 12345

    .NOTES
        Endpoint : GET /v3/events
        Endpoint : GET /v3/events/summary

        As of 2023-03
            Other than the parameters shown here, app specific parameters vary from app to app,
            however I have not found any documentation around this

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Events/Get-RocketCyberEvent.html
#>

    [CmdletBinding(DefaultParameterSetName = 'IndexByEvent')]
    [Alias('Get-RCEvent')]
    Param (
        [Parameter(Mandatory = $true, ParameterSetName = 'IndexByEvent')]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$AppId,

        [Parameter(Mandatory = $false, ParameterSetName = 'IndexByEvent')]
        [ValidateSet('informational', 'suspicious', 'malicious')]
        [string[]]$Verdict,

        [Parameter(Mandatory = $false, ValueFromPipeline = $true, ParameterSetName = 'IndexByEvent')]
        [Parameter(Mandatory = $false, ValueFromPipeline = $true, ParameterSetName = 'IndexByEventSummary')]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64[]]$AccountId,

        [Parameter(Mandatory = $false, ParameterSetName = 'IndexByEvent')]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64]$UserId,

        [Parameter(Mandatory = $false, ParameterSetName = 'IndexByEvent')]
        [ValidateNotNullOrEmpty()]
        [string]$DeviceId,

        [Parameter(Mandatory = $true, ParameterSetName = 'IndexByEventSummary')]
        [switch]$EventSummary,

        [Parameter(Mandatory = $false, ParameterSetName = 'IndexByEvent')]
        [ValidateNotNullOrEmpty()]
        [string]$Details,

        [Parameter(Mandatory = $false, ParameterSetName = 'IndexByEvent')]
        [ValidateNotNullOrEmpty()]
        [string]$Dates,

        [Parameter(Mandatory = $false, ParameterSetName = 'IndexByEvent')]
        [switch]$Config,

        [Parameter(Mandatory = $false, ParameterSetName = 'IndexByEvent')]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'IndexByEvent')]
        [ValidateRange(1, 1000)]
        [int]$PageSize,

        [Parameter(Mandatory = $false, ParameterSetName = 'IndexByEvent')]
        [ValidateNotNullOrEmpty()]
        [string[]]$Sort,

        [Parameter(Mandatory = $false, ParameterSetName = 'IndexByEvent')]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        switch ($PSCmdlet.ParameterSetName) {
            'IndexByEventSummary'   { $ResourceUri = '/v3/events/summary' }
            default                 { $ResourceUri = '/v3/events' }
        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceURI = $ResourceUri
            UriFilter   = Get-RocketCyberUriParameter -BoundParameter $PSBoundParameters -Exclude 'EventSummary'
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-RocketCyberRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Events\Get-RocketCyberEvent.ps1' 224
#Region '.\Public\Firewalls\Get-RocketCyberFirewall.ps1' -1

function Get-RocketCyberFirewall {
<#
    .SYNOPSIS
        Gets RocketCyber firewalls from an account

    .DESCRIPTION
        The Get-RocketCyberFirewall cmdlet gets firewalls from
        all or a defined account ID

        The Get-RocketCyberFirewall cmdlet invokes the GET method of the /v3/firewalls endpoint

    .PARAMETER AccountId
        The account ID associated to the device

        If not provided, data will be pulled for all accounts
        accessible by the API key

        Multiple comma separated values can be inputted

    .PARAMETER DeviceId
        The device ID tied to the device

    .PARAMETER IPAddress
        The IP address tied to the device

        As of 2023-03 this endpoint does not return
        IP address information

        Example:
            172.25.5.254

    .PARAMETER MACAddress
        The MAC address tied to the device

        Example:
            ae:b1:69:29:55:24

        Multiple comma separated values can be inputted

    .PARAMETER Type
        The type of device

        Example:
            SonicWall,Fortinet

        Multiple comma separated values can be inputted

    .PARAMETER Counters
        Flag to include additional firewall counter data

    .PARAMETER Config
        Includes the config object in the response

    .PARAMETER Page
        The target page of data

        This is used with the PageSize parameter to determine how many
        and which items to return

        Default value: 1

    .PARAMETER PageSize
        The number of items to return from the data set

        Default value: 1000

    .PARAMETER Sort
        The sort order for the items queried

        Not all values can be sorted

        Multiple comma separated values can be inputted

        Example:
            accountId:asc
            accountId:desc

    .PARAMETER AllResults
        Returns all items from an endpoint by requesting every page of the results

    .EXAMPLE
        Get-RocketCyberFirewall

        Gets the first 1000 firewalls from all accounts accessible
        by the API key

    .EXAMPLE
        Get-RocketCyberFirewall -AccountId 12345

        The first 1000 firewalls are pulled from AccountId 12345

    .EXAMPLE
        Get-RocketCyberFirewall -MACAddress '11:22:33:aa:bb:cc'

        Get the firewall with the defined MACAddress

    .EXAMPLE
        Get-RocketCyberFirewall -Type SonicWall,Fortinet -AllResults

        Get every firewall with the defined type

    .NOTES
        Endpoint : GET /v3/firewalls

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Firewalls/Get-RocketCyberFirewall.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    [Alias('Get-RCFirewall')]
    Param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true)]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64[]]$AccountId,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$DeviceId,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$IPAddress,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string[]]$MACAddress,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string[]]$Type,

        [Parameter(Mandatory = $false)]
        [switch]$Counters,

        [Parameter(Mandatory = $false)]
        [switch]$Config,

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$Page,

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, 1000)]
        [int]$PageSize,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string[]]$Sort,

        [Parameter(Mandatory = $false)]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceURI = '/v3/firewalls'
            UriFilter   = Get-RocketCyberUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'IPAddress' = 'ipAddress'; 'MACAddress' = 'macAddress' }
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-RocketCyberRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Firewalls\Get-RocketCyberFirewall.ps1' 181
#Region '.\Public\Incidents\Get-RocketCyberIncident.ps1' -1

function Get-RocketCyberIncident {
<#
    .SYNOPSIS
        Gets incident information from the RocketCyber API

    .DESCRIPTION
        The Get-RocketCyberIncident cmdlet gets incident information
        associated to all or a defined account ID

        The Get-RocketCyberIncident cmdlet invokes the GET method of the /v3/incidents endpoint

    .PARAMETER ID
        The RocketCyber incident ID

        Multiple comma separated values can be inputted

    .PARAMETER Title
        The title of the incident

        Example:
            Office

        Multiple comma separated values can be inputted

    .PARAMETER AccountId
        The account ID associated to the incident

        If not provided, data will be pulled for all accounts
        accessible by the API key

        Multiple comma separated values can be inputted

    .PARAMETER Description
        The description of the incident

        Example:
            administrative

        Multiple comma separated values can be inputted

    .PARAMETER Remediation
        The remediation for the incident

        Example:
            permission

        As of 2023-03 this parameter does not appear to work

    .PARAMETER ResolvedAt
        This returns incidents resolved between the start and end date

        Both the start and end dates are optional, but at least one is
        required to use this parameter

        Start Time | End Time

        Example:
            2022-05-09|2022-05-10
            2022-05-09|
                      |2022-05-10

    .PARAMETER CreatedAt
        This returns incidents created between the start and end date

        Both the start and end dates are optional, but at least one is
        required to use this parameter

        Start Time | End Time

        Example:
            2022-05-09|2022-05-10
            2022-05-09|
                      |2022-05-10

    .PARAMETER PublishedAt
        This returns incidents published between the start and end date

        Both the start and end dates are optional, but at least one is
        required to use this parameter

        Start Time | End Time

        Example:
            2022-05-09|2022-05-10
            2022-05-09|
                      |2022-05-10

    .PARAMETER Status
        The type of incidents to request

        Multiple comma separated values can be inputted

        Allowed values:
            'open', 'resolved', 'suppressed'

    .PARAMETER Config
        Includes the config object in the response

    .PARAMETER Page
        The target page of data

        This is used with the PageSize parameter to determine how many
        and which items to return

        Default value: 1

    .PARAMETER PageSize
        The number of items to return from the data set

        Default value: 1000

    .PARAMETER Sort
        The sort order for the items queried

        Not all values can be sorted

        Multiple comma separated values can be inputted

        Example:
            accountId:asc
            title:desc

    .PARAMETER Order
        The order of the sort when the Sort parameter does not define one

        Allowed values:
            'asc', 'desc'

    .PARAMETER AllResults
        Returns all items from an endpoint by requesting every page of the results

    .EXAMPLE
        Get-RocketCyberIncident

        Gets the first 1000 incidents from all accounts accessible
        by the API key

    .EXAMPLE
        Get-RocketCyberIncident -AccountId 12345 -ID 9876

        Gets the defined incident ID from the defined AccountId

    .EXAMPLE
        Get-RocketCyberIncident -Title nmap -ResolvedAt '2023-01-01|'

        Gets the first 1000 incidents from all accounts accessible
        by the API key that were resolved after the defined
        start date with the defined word in the title

    .EXAMPLE
        Get-RocketCyberIncident -Description audit -CreatedAt '|2023-03-01'

        Gets the first 1000 incidents from all accounts accessible
        by the API key that were created before the defined
        end date with the defined word in the description

    .EXAMPLE
        Get-RocketCyberIncident -Status resolved -Sort title:asc -AllResults

        Gets every resolved incident from all accounts accessible
        by the API key and the data is returned by title in
        ascending order

    .NOTES
        Endpoint : GET /v3/incidents

        As of 2023-03:
            Using wildcards in the query string does not work as the endpoint
            already searches via wildcard. If you use a wildcard '*' it
            will not return any results

        The remediation parameter does not appear to work

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Incidents/Get-RocketCyberIncident.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    [Alias('Get-RCIncident')]
    Param (
        [Parameter(Mandatory = $false)]
        [ValidateRange(1, [int]::MaxValue)]
        [int[]]$ID,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string[]]$Title,

        [Parameter(Mandatory = $false, ValueFromPipeline = $true)]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64[]]$AccountId,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string[]]$Description,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$Remediation,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$ResolvedAt,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$CreatedAt,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$PublishedAt,

        [Parameter(Mandatory = $false)]
        [ValidateSet('open', 'resolved', 'suppressed')]
        [string[]]$Status,

        [Parameter(Mandatory = $false)]
        [switch]$Config,

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$Page,

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, 1000)]
        [int]$PageSize,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string[]]$Sort,

        [Parameter(Mandatory = $false)]
        [ValidateSet('asc', 'desc')]
        [string]$Order,

        [Parameter(Mandatory = $false)]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceURI = '/v3/incidents'
            UriFilter   = Get-RocketCyberUriParameter -BoundParameter $PSBoundParameters
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-RocketCyberRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Incidents\Get-RocketCyberIncident.ps1' 267
#Region '.\Public\Office\Get-RocketCyberOffice.ps1' -1

function Get-RocketCyberOffice {
<#
    .SYNOPSIS
        Gets office information from the RocketCyber API

    .DESCRIPTION
        The Get-RocketCyberOffice cmdlet gets office information
        from all or a defined account ID

        The Get-RocketCyberOffice cmdlet invokes the GET method of the /v3/office endpoint

    .PARAMETER AccountId
        The account ID to pull data for

        If not provided, data will be pulled for all accounts
        accessible by the API key

        Multiple comma separated values can be inputted

    .EXAMPLE
        Get-RocketCyberOffice

        Office data will be retrieved from all accounts accessible
        by the API key

    .EXAMPLE
        Get-RocketCyberOffice -AccountId 12345

        Office data will be retrieved from the AccountId 12345

    .EXAMPLE
        12345 | Get-RocketCyberOffice

        Office data will be retrieved from the AccountId 12345

    .NOTES
        Endpoint : GET /v3/office

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Office/Get-RocketCyberOffice.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    [Alias('Get-RCOffice')]
    Param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true)]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64[]]$AccountId
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceURI = '/v3/office'
            UriFilter   = Get-RocketCyberUriParameter -BoundParameter $PSBoundParameters
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-RocketCyberRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Office\Get-RocketCyberOffice.ps1' 77
#Region '.\Public\Reports\Get-RocketCyberReport.ps1' -1

function Get-RocketCyberReport {
<#
    .SYNOPSIS
        Gets a report export from the RocketCyber API

    .DESCRIPTION
        The Get-RocketCyberReport cmdlet gets a CSV or JSON report export of
        incidents, agents, firewalls, events, or suppression rules from the RocketCyber API

        The report is created for a RocketCyber user, so the user ID is required

        The RocketCyber API documentation sends a source-key header (console report key) with
        this request, use the SourceKey parameter when your RocketCyber account requires it

        The Get-RocketCyberReport cmdlet invokes the GET method of the /v3/reportApi endpoint

    .PARAMETER UserId
        The ID of the RocketCyber user the report is created for

    .PARAMETER FileType
        The file type of the report

        Allowed values:
            'csv', 'json'

    .PARAMETER ItemType
        The type of items to include in the report

        Allowed values:
            'incidents', 'agents', 'firewalls', 'events', 'suppressionRules'

    .PARAMETER AccountId
        The account ID to pull data for

        If not provided, data will be pulled for all accounts
        accessible by the API key

        Multiple comma separated values can be inputted

    .PARAMETER AppId
        The app ID, used with the events item type

        Use the Get-RocketCyberApp cmdlet to get app IDs

    .PARAMETER ID
        Filters the report by item ID

        Multiple comma separated values can be inputted

    .PARAMETER Title
        Filters the report by title, used with the incidents item type

        Example:
            *Office*

    .PARAMETER Description
        Filters the report by description, used with the incidents item type

        Example:
            *administrative*

    .PARAMETER Remediation
        Filters the report by remediation, used with the incidents item type

        Example:
            *permission

    .PARAMETER CreatedAt
        This returns items created between the start and end date

        Both the start and end dates are optional, but at least one is
        required to use this parameter

        Start Date | End Date

        Example:
            2022-05-09|2022-05-10
            2022-05-09|
                      |2022-05-10

    .PARAMETER Dates
        The date range for event detections, used with the events item type

        Both the start and end dates are optional, but at least one is
        required to use this parameter

        Start Date | End Date

        Example:
            2022-04-12|2022-05-11

    .PARAMETER RuleName
        Filters the report by rule name, used with the suppressionRules item type

    .PARAMETER IPAddress
        Filters the report by IP address

        Example:
            64*

    .PARAMETER DeviceId
        Filters the report by device ID

    .PARAMETER EventId
        Filters the report by event ID, used with the events item type

        Example:
            4625

    .PARAMETER CreatorId
        Filters the report by the ID of the user that created the item

    .PARAMETER SourceKey
        The console report key that is sent as the source-key header

        The RocketCyber API documentation sends this header with this request, the request
        is rejected (401) by some accounts without it

    .EXAMPLE
        Get-RocketCyberReport -UserId 12345 -FileType json -ItemType suppressionRules

        Gets a JSON report of the suppression rules of all accounts accessible by the API key

    .EXAMPLE
        Get-RocketCyberReport -UserId 12345 -FileType csv -ItemType events -AccountId 2 -AppId 5 -Dates '2022-04-12|2022-05-11'

        Gets a CSV report of the AppId 5 events of account 2 in the defined date range

    .EXAMPLE
        Get-RocketCyberReport -UserId 12345 -FileType csv -ItemType incidents -Title '*Office*' | Set-Content -Path .\Incidents.csv

        Saves a CSV report of the incidents with Office in the title

    .NOTES
        Endpoint : GET /v3/reportApi

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Reports/Get-RocketCyberReport.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    [Alias('Get-RCReport')]
    Param (
        [Parameter(Mandatory = $true)]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64]$UserId,

        [Parameter(Mandatory = $true)]
        [ValidateSet('csv', 'json')]
        [string]$FileType,

        [Parameter(Mandatory = $true)]
        [ValidateSet('incidents', 'agents', 'firewalls', 'events', 'suppressionRules')]
        [string]$ItemType,

        [Parameter(Mandatory = $false, ValueFromPipeline = $true)]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64[]]$AccountId,

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$AppId,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string[]]$ID,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$Title,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$Description,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$Remediation,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$CreatedAt,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$Dates,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$RuleName,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$IPAddress,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$DeviceId,

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64]$EventId,

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64]$CreatorId,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$SourceKey
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceURI = '/v3/reportApi'
            UriFilter   = Get-RocketCyberUriParameter -BoundParameter $PSBoundParameters -Exclude 'SourceKey' -NameMap @{ 'IPAddress' = 'ipAddress' }
        }

        # The debug variable never contains the source key
        $DebugParams = @{} + $InvokeParams
        if ($SourceKey) {
            $InvokeParams['Headers'] = @{ 'source-key' = $SourceKey }
            $DebugParams['Headers'] = @{ 'source-key' = '*******' }
        }

        Set-Variable -Name $ParameterName -Value $DebugParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-RocketCyberRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Reports\Get-RocketCyberReport.ps1' 246
#Region '.\Public\Suppression\Get-RocketCyberSuppressionRule.ps1' -1

function Get-RocketCyberSuppressionRule {
<#
    .SYNOPSIS
        Gets suppression rules from the RocketCyber API

    .DESCRIPTION
        The Get-RocketCyberSuppressionRule cmdlet gets suppression rules
        from all or a defined account ID, or a single suppression rule by its ID

        Parameter set [ Index ] - The Get-RocketCyberSuppressionRule cmdlet invokes the GET method of the /v3/suppression/rules endpoint

        Parameter set [ ById ] - The Get-RocketCyberSuppressionRule cmdlet invokes the GET method of the /v3/suppression/rule/{ruleId} endpoint

    .PARAMETER ID
        The ID of a single suppression rule to return

    .PARAMETER AccountId
        The account ID associated to the suppression rule

        If not provided, data will be pulled for all accounts
        accessible by the API key

        Multiple comma separated values can be inputted

    .PARAMETER UserId
        The RocketCyber user ID, when defined timezone conversions are performed

        Required when a single suppression rule is requested with the ID parameter, the
        modifiedBy value of a suppression rule is a valid user ID

    .PARAMETER RuleId
        Filters the suppression rules by rule ID

        Multiple comma separated values can be inputted

    .PARAMETER RuleName
        Filters the suppression rules by rule name

        Multiple comma separated values can be inputted

    .PARAMETER Status
        The status of the suppression rules to request

        Allowed values:
            'active', 'expired'

    .PARAMETER StopDate
        This returns suppression rules that expire between the start and end date

        Both the start and end dates are optional, but at least one is
        required to use this parameter

        Start Date | End Date

        Example:
            2023-01-01|2023-02-01
            2023-01-01|
                      |2023-02-01

    .PARAMETER UpdatedAt
        This returns suppression rules that were modified between the start and end date

        Both the start and end dates are optional, but at least one is
        required to use this parameter

        Start Date | End Date

        Example:
            2023-01-01|2023-02-01
            2023-01-01|
                      |2023-02-01

    .PARAMETER ModifiedBy
        Filters the suppression rules by the ID of the user that last modified them

        Multiple comma separated values can be inputted

    .PARAMETER Config
        Includes the config object in the response

    .PARAMETER Page
        The target page of data

        This is used with the PageSize parameter to determine how many
        and which items to return

        Default value: 1

    .PARAMETER PageSize
        The number of items to return from the data set

        Default value: 1000

    .PARAMETER Sort
        The sort order for the items queried

        Not all values can be sorted

        Multiple comma separated values can be inputted

        Example:
            ruleId:desc
            modifiedBy:asc

    .PARAMETER AllResults
        Returns all items from an endpoint by requesting every page of the results

    .EXAMPLE
        Get-RocketCyberSuppressionRule

        Gets the first 1000 suppression rules from all accounts accessible
        by the API key

    .EXAMPLE
        Get-RocketCyberSuppressionRule -AccountId 12345 -Status active -AllResults

        Gets every active suppression rule from account 12345

    .EXAMPLE
        Get-RocketCyberSuppressionRule -ID 100 -UserId 563

        Gets the suppression rule with the ID 100, the RocketCyber API requires a user ID for this request

    .NOTES
        Endpoint : GET /v3/suppression/rules
        Endpoint : GET /v3/suppression/rule/{ruleId}

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Suppression/Get-RocketCyberSuppressionRule.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    [Alias('Get-RCSuppressionRule')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64]$ID,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [Parameter(Mandatory = $false, ParameterSetName = 'ById')]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64[]]$AccountId,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [Parameter(Mandatory = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64]$UserId,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64[]]$RuleId,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [ValidateNotNullOrEmpty()]
        [string[]]$RuleName,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [ValidateSet('active', 'expired')]
        [string]$Status,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [ValidateNotNullOrEmpty()]
        [string]$StopDate,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [ValidateNotNullOrEmpty()]
        [string]$UpdatedAt,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64[]]$ModifiedBy,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [switch]$Config,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [ValidateRange(1, 1000)]
        [int]$PageSize,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [ValidateNotNullOrEmpty()]
        [string[]]$Sort,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        switch ($PSCmdlet.ParameterSetName) {
            'ById'  { $ResourceUri = "/v3/suppression/rule/$ID" }
            default { $ResourceUri = '/v3/suppression/rules' }
        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceURI = $ResourceUri
            UriFilter   = Get-RocketCyberUriParameter -BoundParameter $PSBoundParameters -Exclude 'ID'
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-RocketCyberRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Suppression\Get-RocketCyberSuppressionRule.ps1' 224

