param(
    [string[]]$Abis = @("arm64-v8a", "x86_64"),
    [string]$NdkVersion = "28.2.13676358",
    [int]$Jobs = 8,
    [switch]$Force,
    [switch]$DisableKleidiAI
)

$ErrorActionPreference = "Stop"
$sdk = $env:ANDROID_HOME
if (-not $sdk) { $sdk = "$env:LOCALAPPDATA\Android\Sdk" }
$cmake = Join-Path $sdk "cmake\3.22.1\bin\cmake.exe"
$ninja = Join-Path $sdk "cmake\3.22.1\bin\ninja.exe"
$ndk = Join-Path $sdk "ndk\$NdkVersion"
if (-not (Test-Path $ndk)) {
    $alt = Get-ChildItem (Join-Path $sdk "ndk") -Directory | Sort-Object Name -Descending | Select-Object -First 1
    if ($alt) { $ndk = $alt.FullName } else { throw "Android NDK not found in $sdk\ndk" }
}
Write-Host "Using NDK: $ndk"

$root = Split-Path -Parent $PSScriptRoot
$src = Join-Path $root "native\mobimind_llama"
$jniRoot = Join-Path $root "android\app\src\main\jniLibs"

foreach ($abi in $Abis) {
    $build = Join-Path $root "build\native_llama\$abi"
    $useKleidi = ($abi -eq "arm64-v8a") -and (-not $DisableKleidiAI)
    $kleidiFlag = if ($useKleidi) { "-DGGML_CPU_KLEIDIAI=ON" } else { "-DGGML_CPU_KLEIDIAI=OFF" }
    if ($Force -and (Test-Path $build)) { Remove-Item -Recurse -Force $build }
    if (-not (Test-Path (Join-Path $build "build.ninja"))) {
        Write-Host "Configuring $abi ($kleidiFlag)..."
        & $cmake -G Ninja -S $src -B $build `
            "-DCMAKE_TOOLCHAIN_FILE=$ndk\build\cmake\android.toolchain.cmake" `
            "-DANDROID_ABI=$abi" "-DANDROID_PLATFORM=android-24" "-DANDROID_STL=c++_static" `
            "-DCMAKE_BUILD_TYPE=Release" `
            "-DCMAKE_MAKE_PROGRAM=$ninja" `
            "-DGGML_OPENMP=OFF" "-DGGML_NATIVE=OFF" $kleidiFlag "-DGGML_VULKAN=OFF" `
            "-DGGML_LLAMAFILE=ON" "-DGGML_CCACHE=OFF"
        if ($LASTEXITCODE -ne 0) { throw "CMake configure failed for $abi" }
    }
    & $cmake --build $build --target mobimind_llama -j $Jobs
    if ($LASTEXITCODE -ne 0) { throw "Build failed for $abi" }
    $out = Join-Path $jniRoot "$abi"
    New-Item -ItemType Directory -Force -Path $out | Out-Null
    Copy-Item (Join-Path $build "libmobimind_llama.so") (Join-Path $out "libmobimind_llama.so") -Force
    $strip = Join-Path $ndk "toolchains\llvm\prebuilt\windows-x86_64\bin\llvm-strip.exe"
    if (Test-Path $strip) { & $strip --strip-unneeded (Join-Path $out "libmobimind_llama.so") }
    $size = [math]::Round((Get-Item (Join-Path $out "libmobimind_llama.so")).Length / 1MB, 2)
    Write-Host "Built libmobimind_llama.so for $abi ($size MB)"
}
