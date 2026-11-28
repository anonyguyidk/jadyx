# Jadyx TotK Optimizations

This document summarizes the optimizations applied to Jadyx for **The Legend of Zelda: Tears of the Kingdom** on Xbox Series X|S Dev Mode (5GB unified memory limit).

## Package Identity Changes

- **Identity Name**: `Jadyx` → `JadyxTotK`
- **Display Name**: `Jadyx` → `Jadyx (TotK Optimized)`
- **Version**: `0.4.4.3` → `0.4.4.4`
- **Publisher Display Name**: `Jadyx` → `Jadyx TotK`

This allows the optimized build to install **alongside** the original Jadyx without conflicts.

---

## New Settings Added

### Texture Memory Management
| Setting | Default | TotK Value | Description |
|---------|---------|------------|-------------|
| `texture_memory_cap_mib` | 768 | 600 | Hard cap on texture heap memory |
| `texture_memory_line_mib` | 768 | 600 | Memory line where textures start yielding |

### JIT Cache
| Setting | Default | TotK Value | Description |
|---------|---------|------------|-------------|
| `jit_cache_mib` | 128 | 96 | Per-core JIT code cache limit |

### Permafrost (Guest Memory Swap)
| Setting | Default | TotK Value | Description |
|---------|---------|------------|-------------|
| `permafrost_granule_pages` | 64 | 32 | Granule size in 4KB pages (smaller = finer granularity) |
| `permafrost_chunk_pages` | 16 | 8 | Chunk size for read-back windows |
| `permafrost_base_window` | 2 | 4 | Initial read-back window in chunks |
| `permafrost_prefetch_window` | 8 | 16 | Prefetch window for hot granules |

---

## TotK-Specific Game Settings Overrides

Applied automatically when TotK is detected (title IDs: `0x0100F2C0115B6000`, `0x01009ED01241E000`, `0x01006F801232A000`):

```cpp
Settings::values.texture_memory_cap_mib = 600;
Settings::values.texture_memory_line_mib = 600;
Settings::values.jit_cache_mib = 96;
Settings::values.permafrost_granule_pages = 32;
Settings::values.permafrost_chunk_pages = 8;
Settings::values.permafrost_base_window = 4;
Settings::values.permafrost_prefetch_window = 16;
Settings::values.accelerate_astc = AstcDecodeMode::Gpu;
Settings::values.astc_recompression = AstcRecompression::Bc3;
Settings::values.astc_drop_top_level = true;
Settings::values.gpu_unswizzle_enabled = true;
Settings::values.gpu_unswizzle_texture_size = GpuUnswizzleSize::Large;
Settings::values.gpu_unswizzle_stream_size = GpuUnswizzle::High;
Settings::values.gpu_unswizzle_chunk_size = GpuUnswizzleChunk::High;
```

---

## Boot.cfg Optimizations

The build script applies these boot.cfg settings:

```ini
# Memory optimizations for 5GB limit
texture_cap_mib=600
texture_cap_line_mib=600
jit_cache_mib=96

# Permafrost tuning for TotK
permafrost_granule_pages=32
permafrost_chunk_pages=8
permafrost_base_window=4
permafrost_prefetch_window=16

# Shader optimizations
astc=gpu
astc_opaque=bc1
astc_mip0=drop
bc_arrays=native

# GPU unswizzle for large textures
gpu_unswizzle=1

# Pipeline optimizations
async_pipelines=balanced
pso_workers=4
pso_boot_workers=8
pso_prewarm=1
pso_eviction=1

# Memory management
memory_coordinator=1
memory_coordinator_floor_mib=512
guest_swap=1
guest_swap_watch_mib=1536
guest_swap_low_mib=1024
guest_swap_high_mib=1280
guest_swap_idle_ms=8000
guest_swap_probation_ms=1500
guest_swap_reserve_mib=32
guest_swap_batch_mib=64
guest_swap_fill_pages=4
guest_swap_prefetch=1
guest_swap_pause_fill=1
guest_swap_pause_hosts=1

# CPU optimizations
jit_thunks=1
jit_dual_map=1
jit_lock_code=1
jit_lock_exec=1
inline_exclusives=1

# Rendering optimizations
cached_staging=1
cpu_texture_writes=1
heap_compaction_mib=32
small_textures=1
spare_heaps=1
oom_reserve_mib=32

# GPU accuracy
gpu_accuracy=high
dma_accuracy=default
gpu_fence=balanced

# Frame generation for 30fps games
frame_gen=auto
async_record=1
async_present=1
present_queue=1
```

---

## Expected Memory Savings

| Component | Original | Optimized | Savings |
|-----------|----------|-----------|---------|
| Texture heap cap | 768 MiB | 600 MiB | 168 MiB |
| JIT cache (4 cores) | 512 MiB | 384 MiB | 128 MiB |
| Permafrost metadata | ~50 MiB | ~25 MiB | 25 MiB |
| **Total estimated** | | | **~321 MiB** |

---

## Performance Targets

- **Frame time**: < 16.67ms (60 FPS) in lightweight areas, < 33.33ms (30 FPS) in heavy areas
- **Permafrost read-back stall**: < 2ms per frame
- **JIT cache clears**: 0 during gameplay
- **Memory usage**: < 4.8 GiB sustained

---

## Building the Package

Run on Windows with Xbox Dev Mode toolchain:

```powershell
# From jadyx repo root
.\build_totk_optimized.ps1 -BootNro C:\path\to\boot.nro
```

Requirements:
- Windows 10/11 SDK (10.0.17763.0+)
- Visual Studio 2022 with UWP workload
- Mesa spirv_to_dxil.dll (built via `build-spirv-to-dxil.ps1`)
- Xbox Dev Mode enabled console for testing

---

## Files Modified

| File | Changes |
|------|---------|
| `dist/uwp/AppxManifest.xml` | Package identity, display name, version |
| `src/common/settings.h` | New SwitchableSetting definitions |
| `src/common/settings_enums.h` | (No changes needed - uses existing u32) |
| `src/jadyx/app/boot_config.h` | New Permafrost fields in BootConfig |
| `src/jadyx/app/boot_config.cpp` | Parsing for new Permafrost boot.cfg keys |
| `src/jadyx/app/boot_settings.cpp` | Pass new Permafrost config to ConfigureGuestSwap |
| `src/common/permafrost.h` | New Config fields |
| `src/common/permafrost.cpp` | Runtime-configurable granule/chunk sizes |
| `src/core/game_settings.h` | TotK TitleID enum values |
| `src/core/game_settings.cpp` | TotK-specific setting overrides |
| `build_totk_optimized.ps1` | Build script with optimized boot.cfg |

---

## Testing Checklist

- [ ] Package installs alongside original Jadyx (different identity)
- [ ] TotK launches and reaches gameplay
- [ ] Memory usage stays under 5GB sustained
- [ ] Frame rate ≥ 30 FPS in heavy areas (Depths, Hyrule Castle)
- [ ] No JIT cache clears during 30-minute session
- [ ] Permafrost stats show reasonable swap_in_max_us (< 2ms)
- [ ] Texture eviction works (textures re-decode when needed)
- [ ] Frame generation activates for < 28 FPS areas
- [ ] Save/load (Pulse) works correctly
- [ ] No graphics corruption with BC1/BC3 recompression

---

## Rollback Plan

If issues arise:
1. Uninstall `JadyxTotK` package
2. Original `Jadyx` package unaffected
3. Revert changes via git: `git checkout -- .`
4. Rebuild original package