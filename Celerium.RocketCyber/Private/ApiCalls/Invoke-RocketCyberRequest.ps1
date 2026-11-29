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
