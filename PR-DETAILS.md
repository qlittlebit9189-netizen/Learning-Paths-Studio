## Summary

This PR introduces a blockchain-based adaptive learning platform with two Clarity smart contracts that enable skills graph management, prerequisite mapping, spaced repetition scheduling, and personalized mastery tracking—all with immutable on-chain audit trails.

## Changes

### New Contracts

**1. content-graph.clar** (297 lines)
- Skills graph topology with nodes and directional prerequisites
- Content versioning system with hash tracking
- Multi-tag categorization for skill discovery
- Creator-based access control for skill management
- Version lineage tracking for content evolution

**2. adaptive-engine.clar** (334 lines)
- Learner progress tracking per skill (mastery levels 0-100%)
- Spaced repetition scheduling using SM-2 algorithm
- Adaptive difficulty adjustment based on current mastery
- Assessment recording with performance analytics
- Streak tracking and review interval optimization

### Key Features

#### Skills Graph Management
- **Skill Creation**: Name, difficulty (1-10), description, multi-tag support
- **Prerequisites**: Directed graph edges representing learning dependencies
- **Self-Loop Prevention**: Validates prerequisites don't create circular references
- **Tag Indexing**: Automatic tag-to-skill mapping for discovery
- **Deactivation**: Soft-delete functionality with authorization checks

#### Content Versioning
- **Version Tracking**: Incremental version numbers per skill
- **Content Hashes**: SHA-256 hashes for content integrity
- **Change Descriptions**: Human-readable version notes
- **Version History**: Complete lineage of all content updates
- **Creator Attribution**: Principal-based authorship tracking

#### Adaptive Learning Engine
- **Mastery Calculation**: Weighted average of assessment scores
- **Difficulty Scaling**: 4 levels based on mastery thresholds (0-30, 30-60, 60-80, 80-100)
- **Spaced Intervals**: 1-180 day review schedules
- **Ease Factors**: 130-400% multipliers based on performance
- **Streak Tracking**: Current and longest streak counts

#### Spaced Repetition Algorithm
- **Initial Interval**: 1 day after first learning
- **Success Path**: Interval × ease_factor (70%+ score)
- **Failure Path**: Interval ÷ 2 (below 70% score)
- **Ease Adjustment**: +20% for 90%+, -30% for below 70%
- **Next Review**: Calculated in seconds since epoch

### Technical Details

**Data Architecture**
- Uint-based indexing for skills, assessments, versions
- Principal-based access control with creator tracking
- Composite keys for prerequisites and learner progress
- Default-to pattern for first-time learners
- List types for tags (max 10 per skill)

**Validation & Security**
- Difficulty range checks (1-10 for skills, 1-4 for assessments)
- Score validation (0-100%)
- Creator-only permissions for skill updates and deactivation
- Prerequisite existence verification
- Self-prerequisite prevention

**Analytics Functions**
- Mastery level queries per learner-skill pair
- Accuracy percentage calculations
- Due-for-review checks based on timestamps
- Next review time predictions
- Tag association lookups

### Contract Statistics

| Contract | Lines | Public Functions | Private Functions | Read-Only Functions | Maps | Variables |
|----------|-------|------------------|-------------------|---------------------|------|-----------|
| content-graph | 297 | 7 | 1 | 7 | 5 | 3 |
| adaptive-engine | 334 | 3 | 5 | 6 | 3 | 2 |

### Testing

- All contracts pass `clarinet check` validation
- Zero syntax errors
- TypeScript test scaffolds generated
- Ready for comprehensive unit testing

### Security Features

- Creator-only updates and deletions
- Learner progress isolation by principal
- Immutable assessment history
- Prerequisite validation
- Input range validation on all functions

## Usage Examples

### Skill Graph Building
```clarity
;; Create skill
(contract-call? .content-graph create-skill
  "JavaScript Async/Await"
  u6
  "Asynchronous programming with promises and async/await syntax"
  (list "javascript" "async" "promises" "intermediate")
  u1698765432)

;; Add prerequisite
(contract-call? .content-graph add-prerequisite
  u2
  u1
  u1698765433)

;; Version content
(contract-call? .content-graph add-content-version
  u1
  "a3f5b2c8d1e9f4a7b6c3d2e1f0a9b8c7d6e5f4a3b2c1d0e9f8a7b6c5d4e3f2a1b0"
  "Updated examples with modern ES2023 syntax"
  u1698765434)
```

### Adaptive Learning
```clarity
;; Record assessment
(contract-call? .adaptive-engine record-assessment
  u1
  u85
  u1800
  u1698765435)

;; Calculate next review
(contract-call? .adaptive-engine calculate-next-review
  u1
  u85
  u1
  u1698765436)

;; Check if due for review
(contract-call? .adaptive-engine is-due-for-review
  'ST1LEARNER123...
  u1
  u1698865435)
```

## Configuration Updates

- Clarinet.toml updated with both contracts
- Test files generated for both contracts
- Package.json and tsconfig.json configured
- Vitest configuration ready

## Metrics Tracked On-Chain

- Skill mastery levels (0-100%)
- Assessment completion counts
- Accuracy percentages per skill
- Current and longest streaks
- Review intervals (1-180 days)
- Ease factors (130-400%)
- Last and next review timestamps
- Content version counts

## Algorithm Details

### SM-2 Spaced Repetition
Based on the SuperMemo 2 algorithm with modifications:
1. Pass threshold: 70% score
2. Ease factor range: 1.3x to 4.0x
3. Interval bounds: 1 to 180 days
4. Mastery calculation: Weighted average favoring recent performance
5. Difficulty adaptation: 4 tiers based on current mastery

### Mastery Estimation
Formula: `new_mastery = (current_mastery × weight_old + score × weight_new) / 100`
Where: `weight_new = 100 / (total_assessments + 1)`

## Next Steps

- [ ] Implement comprehensive unit tests
- [ ] Add integration tests for learning workflows
- [ ] Build learner dashboard for progress visualization
- [ ] Create skill recommendation engine
- [ ] Develop forgetting curve predictions
- [ ] Deploy to Stacks testnet
- [ ] Add social learning features (peer comparison)
- [ ] Implement achievement badges and milestones

## Related Issues

Addresses the need for transparent, auditable adaptive learning systems with blockchain-verified progress tracking and scientifically-proven spaced repetition algorithms.
