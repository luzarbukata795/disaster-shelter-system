
## Overview

During natural disasters and emergency evacuations, coordinating shelter availability and allocating spots fairly becomes critical. This smart contract system enables:

- Shelter operators to register facilities and manage capacity
- Evacuees to request and receive verified shelter tokens
- Real-time tracking of available shelter spaces
- Fair allocation based on priority levels and timestamps
- Transparent audit trail of all shelter assignments

## Core Features

### Shelter Registration
- Register emergency shelters with location details
- Set maximum capacity limits
- Update availability status (active/inactive)
- Track occupancy in real-time

### Token Allocation
- Request shelter spots with priority levels
- Automated fair allocation algorithm
- Token-based proof of shelter assignment
- Transfer capability for family coordination

### Capacity Management
- Real-time capacity verification
- Automatic waitlist when shelters are full
- Release spots when evacuees depart
- Prevent overbooking and fraud

### Priority System
- Critical (medical emergencies, vulnerable populations)
- High (families with children, elderly)
- Medium (general evacuees)
- Standard request processing

## Technical Architecture

### Data Structures

**Shelters:** Each shelter maintains comprehensive metadata including location coordinates, capacity limits, current occupancy, operator information, and operational status.

**Tokens:** Shelter allocation tokens contain evacuee details, assigned shelter ID, timestamps, priority classification, and validity status.

**Requests:** Pending allocation requests track evacuee information, preferred locations, priority levels, and request timestamps.

### Access Controls

- **Admin:** System initialization, emergency controls
- **Shelter Operators:** Register shelters, update capacity, verify check-ins
- **Evacuees:** Request spots, check status, transfer tokens
- **Public:** Query available capacity, view shelter details

## Usage Scenarios

### Scenario 1: Hurricane Evacuation
A coastal region issues mandatory evacuation orders. Shelter operators register facilities with capacities. Residents request spots through the system, receiving tokens that guarantee their space.

### Scenario 2: Wildfire Emergency
Rapidly spreading wildfire forces immediate evacuations. The system prioritizes elderly and medical-needs residents, automatically allocating them to appropriate shelters with medical facilities.

### Scenario 3: Flood Response
Rising waters require overnight shelter. Families request spots together, and the system allocates contiguous tokens ensuring families stay together at the same location.

## Security Considerations

- Only verified shelter operators can register facilities
- Token forgery prevention through blockchain verification
- Capacity limits strictly enforced
- Audit trail for all allocations and releases
- Emergency admin override for critical situations

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation
```bash
clarinet check
clarinet test
```

### Deployment
Deploy to testnet or mainnet following Clarinet deployment procedures.

## Contract Functions

### Administrative
- `initialize` - Set up system administrator
- `register-shelter` - Add new shelter facility
- `update-shelter-status` - Enable/disable shelters

### Evacuee Operations  
- `request-shelter-spot` - Submit allocation request
- `claim-token` - Retrieve assigned shelter token
- `release-spot` - Free up space when departing
- `transfer-token` - Reassign token to another evacuee

### Query Functions
- `get-shelter-info` - Retrieve shelter details
- `get-available-capacity` - Check remaining spots
- `get-token-details` - View token information
- `get-request-status` - Check allocation status

## Development Roadmap

**Phase 1:** Core shelter registration and capacity tracking  
**Phase 2:** Token allocation and priority system  
**Phase 3:** Waitlist management and automated notifications  
**Phase 4:** Integration with emergency management systems  

## Contributing

This is an emergency management system. Contributions should prioritize reliability, security, and simplicity.

## License

MIT License - use freely for disaster preparedness and response

## Contact

For emergency management agencies interested in deploying this system, please reach out through official channels.

---

*Built with Clarity on Stacks blockchain for transparent, decentralized disaster response coordination.*
