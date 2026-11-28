# SPDX-FileCopyrightText: Copyright 2026 Jadyx Project
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Build script for Jadyx TotK Optimized UWP package
# Run on Windows with Xbox Dev Mode toolchain
#
# Usage:
#   .\build_totk_optimized.ps1 -BootNro C:\path\to\boot.nro
#   .\build_totk_optimized.ps1 -BootNro C:\path\to\boot.nro -PfxPath C:\cert.pfx

[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [string] $BootNro,

    [string] $BuildDir = "build-uwp-totk",
    [string] $OutDir = "build-uwp-totk\package",
    [string] $PublisherCN = "CN=JadyxDev",
    [string] $SpirvToDxil = "..\mesa-build\build-uwp\src\microsoft\spirv_to_dxil\spirv_to_dxil.dll",
    [switch] $RequireShaders,
    [string] $PfxPath,
    [string] $Version = "0.4.4.4"
)

$ErrorActionPreference = "Stop"

# TotK-optimized boot.cfg settings
$TotKBootCfg = @(
    # Memory optimizations for 5GB limit
    "texture_cap_mib=600",
    "texture_cap_line_mib=600",
    "jit_cache_mib=96",
    
    # Permafrost tuning for TotK
    "permafrost_granule_pages=32",
    "permafrost_chunk_pages=8",
    "permafrost_base_window=4",
    "permafrost_prefetch_window=16",
    
    # Shader optimizations
    "astc=gpu",
    "astc_opaque=bc1",
    "astc_mip0=drop",
    "bc_arrays=native",
    
    # GPU unswizzle for large textures
    "gpu_unswizzle=1",
    
    # Pipeline optimizations
    "async_pipelines=balanced",
    "pso_workers=4",
    "pso_boot_workers=8",
    "pso_prewarm=1",
    "pso_eviction=1",
    
    # Memory management
    "memory_coordinator=1",
    "memory_coordinator_floor_mib=512",
    "guest_swap=1",
    "guest_swap_watch_mib=1536",
    "guest_swap_low_mib=1024",
    "guest_swap_high_mib=1280",
    "guest_swap_idle_ms=8000",
    "guest_swap_probation_ms=1500",
    "guest_swap_reserve_mib=32",
    "guest_swap_batch_mib=64",
    "guest_swap_fill_pages=4",
    "guest_swap_prefetch=1",
    "guest_swap_pause_fill=1",
    "guest_swap_pause_hosts=1",
    
    # CPU optimizations
    "jit_thunks=1",
    "jit_dual_map=1",
    "jit_lock_code=1",
    "jit_lock_exec=1",
    "inline_exclusives=1",
    
    # Rendering optimizations
    "cached_staging=1",
    "cpu_texture_writes=1",
    "heap_compaction_mib=32",
    "small_textures=1",
    "spare_heaps=1",
    "oom_reserve_mib=32",
    
    # GPU accuracy
    "gpu_accuracy=high",
    "dma_accuracy=default",
    "gpu_fence=balanced",
    
    # Frame generation for 30fps games
    "frame_gen=auto",
    "async_record=1",
    "async_present=1",
    "present_queue=1",
    
    # Bug tracker
    "bug_tracker=1",
    
    # Logging
    "log_filter=*:Info HW.GPU:Warning"
)

Write-Host "=== Jadyx TotK Optimized Build ==="
Write-Host "BootNro: $BootNro"
Write-Host "BuildDir: $BuildDir"
Write-Host "OutDir: $OutDir"
Write-Host "PublisherCN: $PublisherCN"
Write-Host ""

# Check prerequisites
if (-not (Test-Path $BootNro)) { throw "BootNro not found: $BootNro" }
if (-not (Test-Path $SpirvToDxil)) { 
    Write-Warning "SpirvToDxil not found at $SpirvToDxil - renderer will use CPU fallback"
}

$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Set-Location $repo

# Configure CMake
Write-Host "=== Configuring CMake ==="
cmake -B $BuildDir -S . --preset uwp-x64 `
    -DCMAKE_BUILD_TYPE=Release `
    -DJADYX_PACKAGE_NAME=JadyxTotK `
    -DJADYX_DISPLAY_NAME="Jadyx (TotK Optimized)" `
    -DJADYX_VERSION=$Version

if ($LASTEXITCODE -ne 0) { throw "CMake configure failed" }

# Build
Write-Host "=== Building ==="
cmake --build $BuildDir --config Release --parallel

if ($LASTEXITCODE -ne 0) { throw "Build failed" }

# Package
Write-Host "=== Packaging ==="
$BootCfgArgs = $TotKBootCfg | ForEach-Object { "-BootCfg $_" }
& "$PSScriptRoot\package-appx.ps1" `
    -BootNro $BootNro `
    -BuildDir $BuildDir `
    -OutDir $OutDir `
    -PublisherCN $PublisherCN `
    -SpirvToDxil $SpirvToDxil `
    -RequireShaders:$RequireShaders `
    -PfxPath $PfxPath `
    -Version $Version `
    @BootCfgArgs

if ($LASTEXITCODE -ne 0) { throw "Packaging failed" }

Write-Host ""
Write-Host "=== Build Complete ==="
Write-Host "Package: $OutDir\jadyx.appx"
Write-Host "Install on Xbox Dev Mode via Device Portal"
Write-Host "This package has identity 'JadyxTotK' and will install alongside the original Jadyx"