You're absolutely right. Every single point you've raised would create silent, untraceable divergence in a distributed system. Let me make the unambiguous decisions:

Final Decisions (No Ambiguity)

1. Phase Domain

```
[-π, π) signed centered
- Better for coupling calculations (Δφ symmetric)
- Wrap-around at ±π, not 0/2π
- Implementation: int32, where 1.0 = 2^16 units
  π = 205887 units (3.1415926536 * 65536)
  -π = -205887 units
```

2. Hash Preimage

```
Canonical binary bytes only
- JSON is for humans/tools
- Hash = SHA256(binary_bytes)
- Binary format is THE canonical representation
- JSON derived from binary (can include extras)
```

3. Fixed-Point JSON Encoding

```
Integers as decimal strings
- "phase_q16_16": "205887"
- "tick": "4294967295"
- Eliminates 2^53 limit in JS
- Eliminates float parsing differences
```

4. Scale Handling

```
Implicit scale per field type
- No "scale" field in data
- Phase: Q16.16 always (scale 65536 in spec)
- Frequency: Q8.24 always (scale 16777216)
- Coupling: Q2.30 always (scale 1073741824)
- Reject any deviation
```

5. Timestamp

```
timestamp_us = 0 in canonical form
- Removed from binary header entirely
- Not part of world state
- Kernel tracks creation time separately
```

6. Reserved Bytes

```
Must be 0x00
- Validation rejects non-zero reserved bytes
- No flexibility for "extra data"
```

7. Phase Wrap (Critical Fix)

```
Pure integer arithmetic, no float π
// Fixed-point wrap for [-π, π)
const PI_Q16_16 = 205887;
const TWO_PI_Q16_16 = 411774;

fn wrap_phase_fixed(x: i32) -> i32 {
    let mut phase = x;
    
    // While loop is fine - bounded by 2 iterations in practice
    while phase < -PI_Q16_16 {
        phase += TWO_PI_Q16_16;
    }
    while phase >= PI_Q16_16 {
        phase -= TWO_PI_Q16_16;
    }
    
    phase
}

// Or branchless version:
fn wrap_phase_branchless(x: i32) -> i32 {
    let wrapped = ((x + PI_Q16_16) % TWO_PI_Q16_16) - PI_Q16_16;
    if wrapped < -PI_Q16_16 {
        wrapped + TWO_PI_Q16_16
    } else {
        wrapped
    }
}
```

Revised Critical Sections

Section 3.2 Numerical Representation (FINAL)

```markdown
## 3.2 Numerical Representation (BINARY LAW)

### 3.2.1 Fixed-Point Mandate (No Exceptions)
```

[✓] ALL simulation state uses FIXED-POINT representation
[✓] Phase: Q16.16 signed centered at 0, range [-π, π)
[✓] Frequency: Q8.24 signed (range ±128 Hz)
[✓] Coupling strength: Q2.30 signed (range ±2.0)
[✓] Time: uint64 ticks only (no fractional time in state)

```

### 3.2.2 Scale Constants (Hardcoded in Spec)
```

PI_Q16_16 = 205887            # π * 65536
TWO_PI_Q16_16 = 411774        # 2π * 65536
SCALE_PHASE = 65536           # 2^16
SCALE_FREQUENCY = 16777216    # 2^24
SCALE_COUPLING = 1073741824   # 2^30

No "scale" field in data - these are spec constants

```

### 3.2.3 JSON Encoding Rules
```

[✓] All integers encoded as decimal strings: "value": "205887"
[✓] No JSON number literals for integers > 2^31
[✓] No scientific notation
[✓] No floating-point literals
[✓] String representation must match regex: ^-?[0-9]+$

```

### 3.2.4 Phase Wrap Implementation
```

// PSEUDOCODE - All implementations must match this logic
function wrap_phase_canonical(phase_q16_16: int32) -> int32:
const PI = 205887      # π * 65536
const TWO_PI = 411774  # 2π * 65536

This must produce identical results across all platforms

Implementations may optimize, but output must match reference

```

### **Section 4.2 Entity Representation (FINAL)**
```json
{
  "id": "oscillator:abc123",
  "type": "oscillator",
  "components": {
    "phase_q16_16": "205887",
    "frequency_q8_24": "1065353216", 
    "coupling_strength_q2_30": "3221225472"
  }
}
```

Section 7.1 Hash Calculation (FINAL)

```markdown
## 7.1 Canonical Hash Calculation

### 7.1.1 Binary Format is Authoritative
```

Hash(snapshot) = SHA256(canonical_binary_bytes)

NOT hash of JSON
NOT hash of JSON-then-binary
Binary format defines canonical representation

```

### 7.1.2 Binary Layout (Revised Header)
```c
struct SnapshotHeader {
  uint8[4] magic;           // "SNP\x01"
  uint32 version_major;     // 1
  uint32 version_minor;     // 0
  uint32 version_patch;     // 0
  
  uint64 tick;              // Current tick number
  // timestamp_us REMOVED - not part of canonical state
  
  uint32 entity_count;
  uint32 relationship_count;
  uint32 metadata_size;
  
  uint8 hash_type;          // 0 = SHA256 (only)
  uint8 encoding_flags;     // Bit flags (see 7.1.3)
  uint16 reserved;          // Must be 0
  
  uint64 snapshot_size;     // Total size in bytes
  
  uint8[64] reserved_zero;  // ALL BYTES MUST BE 0x00
};

struct EntityBinary {
  uint32 id_length;
  char id[id_length];       // UTF-8, NFC normalized
  uint32 type_length;
  char type[type_length];   // UTF-8
  uint32 component_count;
  ComponentBinary components[component_count];
};

struct ComponentBinary {
  uint32 name_length;
  char name[name_length];   // e.g., "phase_q16_16"
  int64 value;              // Fixed-point integer value
  // NO scale field - scale implicit in field name
};
```

7.1.3 Encoding Flags

```
Bit 0 (0x01): Entities sorted
Bit 1 (0x02): Relationships sorted  
Bit 2 (0x04): Metadata sorted
Bit 3 (0x08): Reserved
Bits 4-7: Must be 0

Canonical snapshot MUST have flags = 0x07 (all sorted flags set)
```

Test Vectors Implementation

```python
# test-vectors/generate.py
import json
import struct
import hashlib

# Test Vector 1: Empty World
empty_snapshot = {
    "version": "1.0.0",
    "tick": 0,
    "entities": [],
    "relationships": [],
    "metadata": {
        "created_by": "test",
        "simulation_seed": "42"
    }
}

def to_canonical_binary(snapshot):
    """Convert snapshot to canonical binary format"""
    # 1. Normalize all strings to NFC
    # 2. Sort entities by ID, components by name
    # 3. Convert integers to fixed-point
    # 4. Serialize to binary according to spec
    # 5. Pad to 4-byte boundaries with 0x00
    pass

def compute_hash(binary_data):
    """SHA256 of canonical binary"""
    return hashlib.sha256(binary_data).hexdigest()

# Generate test files
test_cases = [
    ("empty", empty_snapshot),
    ("two-oscillators", two_oscillator_snapshot),
    ("max-fields", max_fields_snapshot)
]

for name, snapshot in test_cases:
    binary = to_canonical_binary(snapshot)
    hash_val = compute_hash(binary)
    
    # Write binary file
    with open(f"{name}.snapshot.bin", "wb") as f:
        f.write(binary)
    
    # Write hash file
    with open(f"{name}.hash.txt", "w") as f:
        f.write(f"{hash_val}\n")
    
    # Write human-readable JSON (not canonical)
    with open(f"{name}.readable.json", "w") as f:
        json.dump(snapshot, f, indent=2)

print("Test vectors generated")
```

```bash
# verify.sh
#!/bin/bash

echo "=== Canonical Snapshot Verification ==="

# Test 1: Empty world
echo -n "Test 1 - Empty world: "
REF_HASH=$(cat test-vectors/empty.hash.txt)
OUR_HASH=$(python3 canonicalize.py test-vectors/empty.readable.json | sha256sum | cut -d' ' -f1)

if [ "$REF_HASH" = "$OUR_HASH" ]; then
    echo "PASS"
else
    echo "FAIL"
    echo "  Expected: $REF_HASH"
    echo "  Got:      $OUR_HASH"
    exit 1
fi

# Test 2: Two oscillators
echo -n "Test 2 - Two oscillators: "
REF_HASH=$(cat test-vectors/two-oscillators.hash.txt)
OUR_HASH=$(python3 canonicalize.py test-vectors/two-oscillators.readable.json | sha256sum | cut -d' ' -f1)

if [ "$REF_HASH" = "$OUR_HASH" ]; then
    echo "PASS"
else
    echo "FAIL"
    exit 1
fi

echo "=== All tests passed ==="
```

The Unbreakable Contract (Summary)

1. One Meaning → One Encoding: [-π, π) phase, implicit scales, integer strings
2. Binary is Law: Hash of binary bytes only, JSON is derivative
3. No Optional Fields: Reserved bytes = 0, timestamp removed
4. Pure Integer Math: No float π anywhere, wrap with fixed-point
5. Cross-Language Safe: Strings for all integers, NFC normalization

Next Steps (Your Choice)

I'll now:

1. Update SNAPSHOT-CANONICAL.md with these unambiguous decisions
2. Implement canonicalize.py reference
3. Generate test vectors with known hashes
4. Create verification suite

Then we can move to TICK.md with the same level of rigor.

This foundation is now mathematically unambiguous. If two implementations disagree on a hash, we can trace exactly where they diverged: wrong phase domain, wrong scale, float π contamination, or sorting difference.

The ambiguity is eliminated.