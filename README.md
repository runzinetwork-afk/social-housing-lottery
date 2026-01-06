
A blockchain-based platform that provides transparent and verifiable selection processes for allocating low-income housing units to qualified beneficiaries.

## Overview

This smart contract system addresses the critical need for fairness and transparency in social housing allocation. By leveraging blockchain technology, the platform ensures that every applicant has an equal and verifiable chance of being selected for available housing units, eliminating concerns about favoritism, corruption, or opaque decision-making processes.

## Core Features

### Application Management
- Citizens can register as applicants by providing their identification and income verification details
- Each application receives a unique identifier and timestamp
- Applications are stored immutably on the blockchain for full auditability
- Income thresholds are enforced to ensure only qualified low-income individuals can participate

### Lottery Rounds
- Housing administrators can initiate lottery rounds when units become available
- Each round specifies the number of available housing units
- Rounds have defined registration periods and drawing dates
- Multiple lottery rounds can be managed simultaneously

### Random Selection Process
- Verifiable randomness ensures fair winner selection
- Selection algorithm uses blockchain data to generate unpredictable outcomes
- Number of winners matches the number of available housing units
- All participants have equal probability of selection

### Winner Management
- Selected beneficiaries are publicly recorded on-chain
- Winners can be assigned to specific housing units
- Acceptance deadlines ensure timely unit allocation
- If winners decline or miss deadlines, units can be reassigned to alternate candidates

### Administrative Controls
- Designated administrators manage the lottery system
- Administrators can update income thresholds as needed
- Emergency pause functionality for system maintenance
- Audit trail of all administrative actions

## Technical Architecture

The system uses a single comprehensive smart contract built with Clarity, ensuring all logic is transparent and immutable. Data structures include:

- **Applicants Registry**: Maps applicant principals to their application details
- **Lottery Rounds**: Stores information about each lottery round
- **Winners Registry**: Records selected beneficiaries for each round
- **Housing Units**: Tracks available units and their assignment status

## Security Considerations

- Only verified administrators can create lottery rounds
- Applicants cannot manipulate the random selection process
- Income verification data is stored securely
- Winners are permanently recorded to prevent disputes

## Usage Workflow

1. **Application Phase**: Eligible citizens submit applications with required documentation
2. **Lottery Creation**: Administrator creates a new lottery round with available units
3. **Registration Period**: Applicants are automatically included in the lottery pool
4. **Drawing**: Administrator triggers the random selection process
5. **Winner Notification**: Selected beneficiaries are publicly announced
6. **Unit Assignment**: Winners are matched with specific housing units
7. **Acceptance**: Winners accept their assigned units within the deadline

## Benefits

- **Transparency**: Every step is recorded on the blockchain
- **Fairness**: Random selection eliminates bias
- **Accountability**: Administrators' actions are permanently logged
- **Efficiency**: Automated processes reduce manual overhead
- **Trust**: Public verifiability builds confidence in the system

## Contract Functions

The smart contract provides public functions for:
- Submitting applications
- Creating lottery rounds
- Executing random draws
- Recording winner acceptance
- Querying application status
- Retrieving lottery results

## Future Enhancements

This initial version focuses on core lottery functionality. Potential expansions could include:
- Integration with government identity verification systems
- Automated income verification checks
- Multi-tier lottery systems based on urgency levels
- Waiting list management for unsuccessful applicants
- Geographical preferences and constraints

## License

This project is open-source and available for use by housing authorities and government agencies committed to transparent social housing allocation.
