# StarShipyard - Interstellar Vessel Construction Protocol

A Clarity smart contract for managing shipyards and assigning crew members to starships in a decentralized fleet management system.

## Overview

StarShipyard enables captains to construct shipyards, assign crew members to different ship classes, and coordinate with admirals to launch fleets. The protocol enforces crew size limits, validates ship classifications, and maintains patrol logs for fleet operations.

## Features

- **Shipyard Construction**: Captains can establish shipyards under admiral supervision
- **Crew Assignment**: Assign crew members to specific ship classes with mission briefs
- **Fleet Management**: Admirals can authorize fleet launches
- **Patrol Logging**: Track captain patrol durations and docking times
- **Validation System**: Enforces crew size limits and ship class standards

## Ship Classes

The protocol supports five ship classifications:

1. **SCOUT** - Light reconnaissance vessels
2. **FRIGATE** - Fast combat ships
3. **CRUISER** - Medium-sized warships
4. **DREADNOUGHT** - Heavy battleships
5. **CARRIER** - Large fleet command vessels

## Constants

- **MAX_CREW_SIZE**: 100 crew members per shipyard
- **MIN_CREW_SIZE**: 1 crew member minimum
- **MIN_PATROL_TIME**: 2,592,000 blocks (default patrol duration)

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u500 | ERR-NOT-CAPTAIN | Caller is not authorized as captain |
| u501 | ERR-SHIPYARD-EXISTS | Shipyard already exists for this captain |
| u502 | ERR-SHIPYARD-NOT-FOUND | Shipyard not found for specified captain |
| u503 | ERR-INVALID-CREW | Invalid crew member assignment |
| u504 | ERR-FLEET-LAUNCHED | Operation not allowed on launched fleet |
| u505 | ERR-INVALID-ADMIRAL | Invalid admiral assignment |
| u506 | ERR-INVALID-CLASS | Ship class not recognized |
| u507 | ERR-INVALID-ALLOCATION | Crew allocation exceeds maximum limit |

## Public Functions

### construct-shipyard

```clarity
(construct-shipyard (admiral principal))
```

Creates a new shipyard for the transaction sender (captain) under the supervision of a designated admiral.

**Parameters:**
- `admiral`: Principal address of the supervising admiral

**Requirements:**
- Admiral cannot be the same as captain
- Captain must not already have a shipyard

**Returns:** `(response bool uint)`

---

### assign-crew

```clarity
(assign-crew (member principal) (size uint) (class (string-ascii 11)) (brief (optional (string-utf8 256))))
```

Assigns a crew member to a specific ship class with an optional mission brief.

**Parameters:**
- `member`: Principal address of the crew member
- `size`: Number of crew slots to assign (1-100)
- `class`: Ship class (must be one of the valid SHIP-CLASSES)
- `brief`: Optional mission description (max 256 UTF-8 characters)

**Requirements:**
- Crew member cannot be the captain
- Fleet must not be launched
- Valid ship class required
- Total crew allocation cannot exceed MAX_CREW_SIZE

**Returns:** `(response bool uint)`

**Note:** If an invalid crew size is provided, it will be sanitized to MIN_CREW_SIZE (1).

---

### record-patrol

```clarity
(record-patrol (duration (optional uint)))
```

Records a patrol entry for the captain with docking time and duration.

**Parameters:**
- `duration`: Optional patrol duration in blocks (defaults to min-patrol-time if not provided)

**Returns:** `(response bool uint)`

---

### launch-fleet

```clarity
(launch-fleet (captain principal))
```

Authorizes the launch of a captain's fleet. Can only be called by the designated admiral.

**Parameters:**
- `captain`: Principal address of the captain whose fleet will be launched

**Requirements:**
- Caller must be the assigned admiral
- Fleet must not already be launched

**Returns:** `(response bool uint)`

**Effects:**
- Sets `launched` to true
- Sets `constructing` to false
- Updates last-inspection timestamp

---

## Read-Only Functions

### get-shipyard

```clarity
(get-shipyard (captain principal))
```

Retrieves shipyard information for a specific captain.

**Returns:** `(optional { constructing: bool, admiral: principal, last-inspection: uint, launched: bool, total-crew: uint })`

---

### get-crew-assignment

```clarity
(get-crew-assignment (captain principal) (member principal))
```

Retrieves crew assignment details for a specific member under a captain.

**Returns:** `(optional { crew-size: uint, ship-class: (string-ascii 11), mission-brief: (optional (string-utf8 256)) })`

---

### is-shipyard-operational

```clarity
(is-shipyard-operational (captain principal))
```

Checks if a shipyard is currently operational (constructing but not launched).

**Returns:** `bool`

---

## Data Structures

### Shipyards Map

Stores shipyard information indexed by captain principal:

```clarity
{
    constructing: bool,        // Whether shipyard is in construction phase
    admiral: principal,        // Supervising admiral
    last-inspection: uint,     // Block height of last inspection
    launched: bool,            // Whether fleet has been launched
    total-crew: uint          // Total crew members assigned
}
```

### Crew Assignments Map

Stores crew assignments indexed by captain and member principals:

```clarity
{
    crew-size: uint,                           // Number of crew slots
    ship-class: (string-ascii 11),            // Assigned ship class
    mission-brief: (optional (string-utf8 256)) // Optional mission description
}
```

### Captain Logs Map

Stores patrol information indexed by captain principal:

```clarity
{
    last-docking: uint,      // Block height of last docking
    patrol-duration: uint    // Duration of patrol in blocks
}
```
