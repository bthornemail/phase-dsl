# Snapshot Canonicalization Specification v1.0 (Consolidated)

_Base specification extracted from `Untitled 5.md`, with final decision overrides extracted from `Untitled 6.md` appended below._

## Base Specification

## 1. Core Philosophy

A snapshot is **THE** authoritative representation of world state at a specific tick. Two snapshots are identical **if and only if** their canonical representations are byte-identical.

## 2. Canonical Format

### 2.1 Binary Format (Primary)
```

SnapshotBinary {
header: SnapshotHeader    // 128 bytes
entities: EntityBlock[]   // Variable length
relationships: RelBlock[] // Variable length
  metadata: MetadataBlock   // Variable length
checksum: uint256         // 32 bytes
}

```

### 2.2 JSON Format (Human-readable)
```

{
"version": "1.0.0",
"tick": 4294967295,
"hash": "sha256:...",
"entities": [...],
"relationships": [...],
"metadata": {...}
}

```

## 3. Header Specification

### 3.1 Binary Layout (Little-endian)
```c
struct SnapshotHeader {
  uint8[4] magic;           // "SNP\x01"
  uint32 version_major;     // 1
  uint32 version_minor;     // 0
  uint32 version_patch;     // 0
  
  uint64 tick;              // Current tick number
  uint64 timestamp_us;      // Microseconds since epoch (informational only)
  
  uint32 entity_count;
  uint32 relationship_count;
  uint32 metadata_size;
  
  uint8 hash_type;          // 0 = SHA256, 1 = BLAKE3
  uint8 encoding_flags;     // Bit flags
  uint16 reserved;
  
  uint64 snapshot_size;     // Total size in bytes
  
  uint8[64] reserved;       // Future expansion
};
```

4. Entity Canonicalization Rules

4.1 Entity Ordering

```
[✓] Entities sorted by ID lexicographically (UTF-8 byte order)
[✓] IDs must be valid UTF-8
[✓] IDs normalized to NFC form
[✓] No duplicate IDs allowed
```

4.2 Entity Representation

```json
{
  "id": "oscillator:abc123",
  "type": "oscillator",
  "components": {
    "phase": {"value": 205887, "scale": 65536},
    "frequency": {"value": 106535, "scale": 16777216},
    "coupling_strength": {"value": 322122547, "scale": 1073741824}
  }
}
```

4.3 Component Ordering

```
[✓] Components sorted by name lexicographically
[✓] Component values encoded as {"value": integer, "scale": integer}
[✓] No floating-point literals
[✓] Scale must be power of two (enables bit-shift operations)
```

5. Relationship Canonicalization

5.1 Relationship Structure

```json
{
  "id": "coupling:oscA→oscB",
  "type": "coupling",
  "source": "oscillator:abc123",
  "target": "oscillator:def456",
  "properties": {
    "strength": {"value": 107374182, "scale": 1073741824}
  }
}
```

5.2 Relationship Ordering

```
[✓] Relationships sorted by: type → source → target
[✓] For same type, source, target: sort by ID
[✓] No self-relationships (source ≠ target)
[✓] Source and target must reference valid entity IDs
```

6. Metadata Rules

6.1 Required Metadata

```json
{
  "created_by": "simulation:v1.0",
  "creation_tick": 4294967295,
  "previous_hash": "sha256:...",
  "simulation_seed": 42,
  "flags": {
    "is_checkpoint": false,
    "is_rollback_point": true,
    "compression": "none"
  }
}
```

6.2 Metadata Ordering

```
[✓] Key-value pairs sorted by key lexicographically
[✓] Keys must be valid UTF-8 identifiers [a-zA-Z0-9_]
[✓] Values must be JSON primitives (no nested objects in canonical form)
[✓] Arrays allowed but must be sorted if order matters
```

7. Canonical Hash Calculation

7.1 Hash Input Preparation

```
function prepare_for_hashing(snapshot):
  # 1. Serialize to canonical JSON
  json = to_canonical_json(snapshot)
  
  # 2. Apply canonical JSON rules:
  #    - No whitespace
  #    - No trailing commas  
  #    - Sorted keys at all levels
  #    - Fixed-point values as {"value": X, "scale": Y}
  #    - UTF-8 encoding
  
  # 3. UTF-8 normalize
  normalized = unicodedata.normalize('NFC', json)
  
  # 4. Compute hash
  return sha256(normalized.encode('utf-8'))
```

7.2 Hash Verification Protocol

```
function verify_snapshot_integrity(snapshot):
  # 1. Compute expected hash
  expected = snapshot.header.hash
  
  # 2. Recompute from data
  actual = prepare_for_hashing(snapshot.data)
  
  # 3. Compare
  if expected != actual:
    # Determine where divergence occurred
    differences = find_canonicalization_differences(snapshot)
    raise CanonicalizationError(differences)
  
  return True
```

8. Serialization Rules

8.1 JSON Canonicalization Rules

```
RFC 8785 (JSON Canonicalization Scheme) PLUS:
1. All numbers represented as strings of fixed-point integers
2. Object keys sorted recursively
3. No duplicate keys
4. No unnecessary fractional parts
5. No scientific notation
6. UTF-8 encoding only
7. No BOM
```

8.2 Binary Serialization Rules

```
1. Little-endian byte order (mandatory)
2. All integers in native size (no variable-length)
3. Strings: length(uint32) + UTF-8 bytes (no null terminator)
4. Arrays: length(uint32) + elements
5. Padding: 4-byte alignment for all structs
6. No compression in canonical form
```

9. Versioning and Migration

9.1 Version Header

```
Version = major.minor.patch
- major change: Breaks canonicalization → new hash family
- minor change: Adds optional fields → backward compatible
- patch change: Bug fixes → same hash
```

9.2 Migration Protocol

```
function migrate_snapshot(old_snapshot, target_version):
  # 1. Parse old snapshot
  # 2. Apply migration rules in order
  # 3. Re-canonicalize
  # 4. Verify new hash
  
  # Migration must be deterministic
  # Same input → same output across all nodes
```

9.3 Migration Example

```python
def migrate_v1_0_to_v1_1(snapshot):
    """Add simulation_seed field to metadata"""
    new_metadata = snapshot.metadata.copy()
    
    # Add missing field with default
    if 'simulation_seed' not in new_metadata:
        new_metadata['simulation_seed'] = 42
    
    # Re-sort metadata keys
    new_metadata = dict(sorted(new_metadata.items()))
    
    # Create new snapshot
    return Snapshot(
        header=snapshot.header._replace(version_minor=1),
        entities=snapshot.entities,
        relationships=snapshot.relationships,
        metadata=new_metadata
    )
```

10. Cross-Platform Verification

10.1 Test Vectors

```
Test Vector 1: Empty World
{
  "version": "1.0.0",
  "tick": 0,
  "entities": [],
  "relationships": [],
  "metadata": {"created_by": "test"}
}
Expected Hash: 5df6e0e27... (pre-computed)

Test Vector 2: Two Coupled Oscillators
[Provided in Appendix A]

Test Vector 3: Maximum size test
[Provided in Appendix B]
```

10.2 Platform-Specific Rules

```
Linux x64:   Must produce canonical hashes
Windows x64: Must produce identical hashes  
macOS ARM64: Must produce identical hashes
WebAssembly: Must produce identical hashes

Verification: All platforms must agree on test vectors
```

11. Implementation Requirements

11.1 Mandatory Functions

```python
class SnapshotSystem:
    def canonicalize(self, snapshot: RawSnapshot) -> CanonicalSnapshot:
        """Convert to canonical form"""
    
    def hash(self, snapshot: CanonicalSnapshot) -> bytes:
        """Compute canonical hash"""
    
    def verify(self, snapshot: CanonicalSnapshot) -> bool:
        """Verify snapshot integrity"""
    
    def migrate(self, snapshot: CanonicalSnapshot, 
                target_version: str) -> CanonicalSnapshot:
        """Migrate between versions"""
```

11.2 Performance Requirements

```
Canonicalization of 10,000 entities: < 100ms
Hash computation of 10MB snapshot: < 50ms
Serialization/deserialization: < 1ms per MB
```

12. Error Conditions

12.1 Invalid Snapshot Conditions

```
Condition: Duplicate entity ID
Response: REJECT, error "DUPLICATE_ENTITY_ID"

Condition: Invalid UTF-8 in ID
Response: REJECT, error "INVALID_UTF8"

Condition: Scale not power of two
Response: REJECT, error "INVALID_SCALE"

Condition: Hash mismatch
Response: REJECT, error "HASH_MISMATCH"

Condition: Version unsupported
Response: REJECT, error "UNSUPPORTED_VERSION"
```

12.2 Recovery Protocol

```
1. Log error with context
2. Preserve original bytes for forensic analysis
3. Attempt automatic repair if possible
4. If repair fails, request resync from peer
5. Update blacklist of invalid snapshots
```

13. Security Considerations

13.1 Hash Collision Resistance

```
Use SHA-256 as primary hash
BLAKE3 as optional accelerated hash
Consider periodic hash algorithm migration
Monitor cryptographic advancements
```

13.2 Denial of Service Protection

```
Maximum snapshot size: 1GB
Maximum entity count: 10,000,000
Maximum relationship count: 100,000,000
Rate limiting on snapshot validation
```

14. Appendices

Appendix A: Test Vector 2 (Two Oscillators)

```json
{
  "version": "1.0.0",
  "tick": 42,
  "entities": [
    {
      "id": "osc:1",
      "type": "oscillator",
      "components": {
        "frequency": {"value": 1065353216, "scale": 16777216},
        "phase": {"value": 0, "scale": 65536}
      }
    },
    {
      "id": "osc:2", 
      "type": "oscillator",
      "components": {
        "frequency": {"value": 1728082432, "scale": 16777216},
        "phase": {"value": 205887, "scale": 65536}
      }
    }
  ],
  "relationships": [
    {
      "id": "coupling:1→2",
      "type": "coupling",
      "source": "osc:1",
      "target": "osc:2",
      "properties": {
        "strength": {"value": 536870912, "scale": 1073741824}
      }
    }
  ],
  "metadata": {
    "created_by": "test",
    "simulation_seed": 42
  }
}
Expected Hash: 8a5d3f9b... (to be computed)
```

Appendix B: Reference Implementations

```
Python: /reference/python/canonical.py
Rust: /reference/rust/src/canonical.rs
C++: /reference/cpp/canonical.cpp
TypeScript: /reference/typescript/canonical.ts

All must produce identical output for all test vectors.
```

---

Implementation Priority

1. Week 1: Reference implementation in Python (verification)
2. Week 2: Production implementation in Rust (performance)
3. Week 3: Cross-platform validation suite
4. Week 4: Integration with kernel snapshot system

The Unbreakable Rule

If two snapshots have the same canonical hash, they represent EXACTLY the same world state. No exceptions. No interpretations. This is the foundation upon which everything else is built.

---

This spec eliminates ALL ambiguity. There's exactly one way to represent each snapshot. If any two nodes disagree on the hash, we can trace exactly where the canonicalization diverged.

Now I need your sharpest critique: Where are the remaining ambiguities? What edge cases have I missed? Once this spec is locked, the foundation is truly solid.

After this, I'll tackle:

1. TICK.md (fixed, unambiguous time model)
2. Failure escalation matrix (clear decision tree for every error)
3. Golden physics corpus (known-good test vectors)


---

## Final Decision Overrides (from Untitled 6)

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
