# Learning-Paths-Studio

A blockchain-based adaptive learning platform powered by Clarity smart contracts, featuring skills graphs, spaced repetition algorithms, and personalized assessments for optimal knowledge retention and mastery.

## Overview

Learning-Paths-Studio creates transparent, immutable learning pathways using smart contracts on the Stacks blockchain. The platform leverages prerequisite mapping, content versioning, mastery estimation, and scientifically-proven spaced repetition schedules to deliver personalized learning experiences that adapt to each learner's pace and performance.

## Core Features

### Skills Graph & Prerequisites
- Hierarchical skill dependency mapping
- Prerequisites enforcement for learning sequences
- Multiple prerequisite paths support
- Skill versioning and content evolution tracking
- Tag-based content organization and discovery

### Adaptive Learning Engine
- Real-time mastery estimation based on performance
- Spaced repetition scheduling using SM-2 algorithm
- Personalized assessment difficulty adjustment
- Learning velocity tracking and prediction
- Forgetting curve modeling and intervention

### Content Management
- Immutable content versioning with hashes
- Tag taxonomy for categorization
- Prerequisite relationship tracking
- Content creator attribution
- Update history and lineage

### Personalization
- Individual learner progress tracking
- Adaptive difficulty adjustment
- Review schedule optimization
- Performance analytics
- Mastery milestone recognition

## Smart Contracts

### content-graph
Manages the knowledge graph structure with prerequisites, versioning, and tagging:
- **Skill Nodes**: Create and manage skills with metadata, difficulty levels, and descriptions
- **Prerequisite Mapping**: Define directional dependencies between skills
- **Content Versioning**: Track content iterations with version numbers and change descriptions
- **Tagging System**: Categorize skills with multiple tags for discovery and organization
- **Graph Queries**: Navigate skill relationships and validate learning paths

### adaptive-engine
Powers the personalization and scheduling algorithms:
- **Mastery Tracking**: Estimate learner proficiency (0-100%) based on assessments
- **Spaced Repetition**: Calculate optimal review intervals using forgetting curves
- **Assessment Scheduling**: Determine next review dates based on performance and intervals
- **Personalized Difficulty**: Adjust question difficulty to learner's current mastery level
- **Performance Analytics**: Track accuracy, streak counts, and learning velocity
- **Intervention Triggers**: Identify when learners need additional support

## Technical Architecture

### Data Structure
- Efficient uint-based indexing for skills and learners
- Principal-based access control for content creators
- String-ascii for descriptions and tags
- Timestamp tracking for all events
- List types for tags and prerequisites

### Access Control
- Creator-only permissions for skill updates
- Learner-specific progress isolation
- Public read access for transparency
- Admin functions restricted to contract deployer

## Use Cases

1. **Online Education Platforms**: Adaptive coursework with prerequisite enforcement
2. **Corporate Training**: Skills-based learning paths with mastery tracking
3. **Language Learning**: Spaced repetition vocabulary and grammar practice
4. **Certification Programs**: Structured learning with prerequisite validation
5. **Coding Bootcamps**: Progressive skill building with adaptive assessments

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development tool
- [Node.js](https://nodejs.org/) - JavaScript runtime for testing
- Git - Version control

### Installation

```bash
git clone <repository-url>
cd Learning-Paths-Studio
clarinet check
```

### Running Tests

```bash
npm test
```

### Deployment

Deploy to Stacks testnet:
```bash
clarinet integrate
```

Deploy to Stacks mainnet:
```bash
clarinet deploy --mainnet
```

## Contract Interaction

### Create Skill Node
```clarity
(contract-call? .content-graph create-skill
  "JavaScript Fundamentals"
  u5
  "Core JavaScript concepts including variables, functions, and control flow"
  (list "programming" "javascript" "beginner")
  u1698765432)
```

### Add Prerequisite
```clarity
(contract-call? .content-graph add-prerequisite
  u2
  u1
  u1698765433)
```

### Record Learner Performance
```clarity
(contract-call? .adaptive-engine record-assessment
  u1
  u85
  u30
  u1698765434)
```

### Calculate Next Review
```clarity
(contract-call? .adaptive-engine calculate-next-review
  u1
  u85
  u1
  u1698765435)
```

## Development

### Project Structure
```
Learning-Paths-Studio/
├── contracts/              # Clarity smart contracts
│   ├── content-graph.clar
│   └── adaptive-engine.clar
├── tests/                 # Contract test files
├── settings/              # Network configuration
├── Clarinet.toml          # Project configuration
└── package.json           # Dependencies
```

### Testing Strategy
- Unit tests for individual functions
- Integration tests for learning workflows
- Edge case testing for mastery calculations
- Performance tests for large skill graphs

## Security Considerations

- Creator-only permissions for skill modifications
- Learner progress isolation prevents data leakage
- Immutable assessment history
- Prerequisite validation prevents invalid paths
- Input validation on all public functions

## Spaced Repetition Algorithm

The platform implements a modified SM-2 (SuperMemo 2) algorithm:

1. **Initial Interval**: 1 day after first learning
2. **Subsequent Intervals**: Multiplied by easiness factor based on performance
3. **Easiness Factor**: Adjusted based on assessment accuracy (0-100%)
4. **Minimum Interval**: 1 day
5. **Maximum Interval**: 180 days

Formula: `next_interval = previous_interval × easiness_factor × performance_modifier`

## Metrics & Analytics

Track key learning metrics on-chain:
- Skill mastery levels (0-100%)
- Total assessments completed
- Average accuracy per skill
- Current learning streak
- Review compliance rate
- Time to mastery for each skill
- Prerequisite completion percentage

## Roadmap

- [ ] Phase 1: Core skill graph and prerequisite mapping
- [ ] Phase 2: Basic mastery tracking and assessment recording
- [ ] Phase 3: Spaced repetition scheduling implementation
- [ ] Phase 4: Advanced analytics and performance predictions
- [ ] Phase 5: Social learning features and peer comparison

## Contributing

Contributions are welcome! Please follow these guidelines:
1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet check`
5. Submit a pull request with detailed description

## License

MIT License - see LICENSE file for details

## Contact

For questions, issues, or collaboration opportunities, please open an issue on GitHub.

## Acknowledgments

Built with Clarity for the Stacks blockchain, enabling transparent and auditable adaptive learning systems with blockchain-verified mastery and progress tracking.
