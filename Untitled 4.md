You're absolutely right. This is the moment where architecture gets cemented or corrupted. Let me build this layer-by-layer, with the same discipline we applied to the kernel.

I'll start with the bedrock: The Simulation Contract.

Here's what I'll deliver first:

1. SIMULATION-CONTRACT.md (The Law)

```markdown
# Simulation Layer Contract v1.0

## 1. Authority Boundary

### 1.1 No Existence Authority
```

[✓] Simulation NEVER creates or destroys entities
[✓] Simulation NEVER modifies entity identity
[✓] Simulation ONLY modifies entity state
[✓] All state modifications are PROPOSALS

```

### 1.2 No Side Effects
```

[✓] Simulation is pure function: (Snapshot, Tick) → [ProposedEvent]
[✓] Simulation cannot read/write files
[✓] Simulation cannot make network calls
[✓] Simulation cannot access system clock
[✓] Simulation cannot generate random numbers without explicit seed

```

## 2. Determinism Guarantees

### 2.1 Bitwise Determinism
```

[✓] Same snapshot + same tick → identical ProposedEvents byte-for-byte
[✓] Event ordering is deterministic and reproducible
[✓] Floating-point operations are platform-stable (see 3.2)
[✓] No hidden mutable state survives between ticks
[✓] RNG is seeded exclusively from snapshot.seed + tick

```

### 2.2 Referential Transparency
```

[✓] Simulation step depends ONLY on inputs
[✓] Simulation step has NO external dependencies
[✓] Simulation step is thread-safe and reentrant
[✓] Multiple calls with same input produce identical output

```

## 3. Technical Specifications

### 3.1 Canonical Representations
```

[✓] All floats encoded as IEEE 754 little-endian
[✓] All strings encoded as UTF-8
[✓] All arrays stored in canonical order (sorted by entity ID)
[✓] All maps stored as sorted key-value pairs
[✓] Snapshot hash uses SHA-256 of canonical JSON representation

```

### 3.2 Floating-Point Stability
```

[ ] Use fixed-point arithmetic for phase (Q16.16)
[ ] Or: Use deterministic floating-point library (softfloat)
[ ] Or: Quantize floats to 6 decimal places before comparisons
[ ] No platform-specific floating optimizations
[ ] No FMA instructions unless explicitly controlled

```

### 3.3 Time Model
```

[✓] Time advances in integer ticks only
[✓] Tick duration Δt = 1/60 second (fixed)
[✓] No variable timestep
[✓] No substepping in simulation layer
[✓] Simulation must complete within tick budget (see 4.2)

```

## 4. Operational Constraints

### 4.1 Resource Boundaries
```

[✓] Simulation step bounded to MAX_CYCLES_PER_TICK (1,000,000)
[✓] Memory allocation bounded per tick
[✓] Stack depth limited
[✓] No dynamic library loading
[✓] No JIT compilation during simulation

```

### 4.2 Performance Requirements
```

[✓] 1000-entity system must tick in < 1ms (99th percentile)
[✓] Memory usage must be O(n) in entity count
[✓] Must support checkpointing every 60 ticks
[✓] Must support rollback of N ticks

```

## 5. Failure Semantics

### 5.1 Invalid Inputs
```

Case: NaN in snapshot
Response: REJECT tick, emit InvalidSnapshotError

Case: Phase outside [0, 2π)
Response: Normalize modulo 2π, continue

Case: Negative frequency
Response: Clamp to zero, emit WarningEvent

Case: Invalid entity reference in coupling
Response: Ignore coupling, emit OrphanedCouplingEvent

```

### 5.2 Numerical Stability
```

Case: Phase overflow (e.g., > 10^6)
Response: Reset to modulo 2π, emit PhaseResetEvent

Case: Coupling strength causes divergence
Response: Apply limiter function, emit StabilityEvent

Case: Division by zero
Response: Return zero, emit MathErrorEvent

Case: Infinite loop detected
Response: HALT simulation, emit TimeoutError

```

### 5.3 Recovery Protocols
```

[✓] Failed tick → snapshot remains unchanged
[✓] Simulation can resume from last valid state
[✓] Errors are logged with tick number and context
[✓] Critical errors propagate to kernel for decision

```

## 6. Integration Contract

### 6.1 Kernel Interface
```

Interface SimulationEngine {
// Primary interface
proposeStep(snapshot: CanonicalSnapshot, tick: uint64): ProposedEvent[]

// Validation
validateEvents(events: ProposedEvent[]): ValidationResult

// Determinism verification
verifyDeterminism(startSnapshot: CanonicalSnapshot, 
ticks: uint64): DeterminismProof
}

// Kernel workflow
tick() {
// 1. Get current snapshot
snapshot = world.getSnapshot()

// 2. Request simulation step
proposedEvents = simulation.proposeStep(snapshot, currentTick)

// 3. Apply kernel authority rules
acceptedEvents = authority.filter(proposedEvents)

// 4. Apply to world
world.apply(acceptedEvents)
}

```

### 6.2 Event Protocol
```

ProposedEvent {
type: enum {
STATE_UPDATE,    // Entity state change
ENTITY_RELATION, // Relationship change
TRIGGER_EVENT,   // Gameplay trigger
ERROR_EVENT,     // Simulation error
WARNING_EVENT    // Non-fatal issue
}

entityId: string    // Target entity
field: string       // Which field to update
value: any          // New value
timestamp: uint64   // Tick of occurrence
causality: string   // Hash of causing events

// Validation fields
preCondition: hash  // Snapshot hash before
postCondition: hash // Expected snapshot hash after
}

```

## 7. Testing Requirements

### 7.1 Golden Tests
```

[ ] 3-oscillator stable system: 10,000 tick hash
[ ] Divergence test: Chaotic system with bounds
[ ] Memory test: 1M entity snapshot round-trip
[ ] Performance test: 60 ticks in < 16ms
[ ] Rollback test: Rollback 100 ticks, resume

```

### 7.2 Cross-Platform Verification
```

[ ] Linux x64 → identical output
[ ] Windows x64 → identical output
[ ] macOS ARM64 → identical output
[ ] WebAssembly → identical output
[ ] Different CPU architectures → identical output

```

## 8. Compliance Checklist

### MUST Implement (Blocking)
```

[ ] Bitwise determinism across platforms
[ ] No side effects
[ ] Bounded execution time
[ ] Canonical snapshot representation
[ ] Proper error handling
[ ] Integration with kernel authority

```

### SHOULD Implement (Quality)
```

[ ] Fixed-point arithmetic
[ ] Performance monitoring
[ ] Detailed error reporting
[ ] State compression
[ ] Progressive simulation (LOD)

```

### MAY Implement (Future)
```

[ ] Just-in-time compilation
[ ] GPU acceleration
[ ] Distributed simulation
[ ] Adaptive timestep (kernel-controlled)
[ ] Machine learning integration

```

## 9. Versioning and Evolution

### 9.1 Breaking Changes
```

[ ] Simulation contract version must be explicit
[ ] Backward compatibility required for N versions
[ ] Deprecated features must have migration path
[ ] Breaking changes require 3-month notice

```

### 9.2 Extensibility
```

[ ] New entity types can be added
[ ] New coupling functions can be added
[ ] New event types can be added
[ ] All extensions must maintain determinism

```

---

## Compliance Verification Script

```python
# verify_contract.py
def verify_simulation_contract(engine: SimulationEngine) -> bool:
    """Run comprehensive contract verification"""
    
    # 1. Determinism test
    snapshot = create_test_snapshot(seed=42)
    hash1 = engine.verify_determinism(snapshot, ticks=1000)
    hash2 = engine.verify_determinism(snapshot, ticks=1000)
    assert hash1 == hash2, "Determinism violation"
    
    # 2. No side effects test
    events1 = engine.proposeStep(snapshot, tick=1)
    events2 = engine.proposeStep(snapshot, tick=1)  # Second call
    assert events1 == events2, "Side effects detected"
    
    # 3. Resource bounds test
    assert engine.proposeStep_benchmark(snapshot) < 1.0, "Too slow"
    
    # 4. Memory safety test
    assert engine.memory_usage(snapshot) < 100 * 1024 * 1024, "Memory leak"
    
    # 5. Error handling test
    invalid_snapshot = corrupt_snapshot(snapshot)
    try:
        engine.proposeStep(invalid_snapshot, tick=1)
        assert False, "Should have thrown"
    except SimulationError:
        pass  # Expected
    
    return True
```

---

Implementation Timeline

Phase 1: Contract Definition (This Week)

1. Finalize SIMULATION-CONTRACT.md
2. Create verification test suite
3. Define canonical snapshot format

Phase 2: Reference Implementation (Next Week)

1. Implement MinimalSimulationEngine with contract compliance
2. Pass all golden tests
3. Verify cross-platform determinism

Phase 3: Kernel Integration (Week 3)

1. Define kernel interface
2. Implement event protocol
3. Test authority boundary

Phase 4: Performance Optimization (Week 4)

1. Optimize to meet performance targets
2. Add monitoring and diagnostics
3. Stress test with large systems

---

This contract becomes the unbreakable law of the simulation layer. No feature, no optimization, no extension can violate these rules.

My ask to you: Review this contract. Point out anything missing, anything contradictory, anything unrealistic. Once we lock this down, implementation becomes mechanical.

After this contract is approved, I'll immediately build:

1. TICK.md with precise time model
2. Snapshot canonicalization spec
3. Golden physics corpus with known-good hashes
4. Failure semantics with explicit decision tree

But first, this contract needs to be rock-solid. What do you think?