# Final Generative UI Architecture Specification

**Version:** 1.0 (Final)  
**Date:** February 2026  
**Purpose:** Research implementation of task-centric dynamic workspaces for openSIS

---

## 1. System Overview

This architecture transforms traditional page-based interfaces into **task-centric dynamic workspaces** through a 6-layer pipeline with integrated error handling and user clarification mechanisms.

### Core Pipeline

```mermaid
graph TD
    User[User Intent] --> L1[Layer 1: Intent Capture]
    L1 --> L2[Layer 2: Interpretation]
    L2 --> ClarCheck{Needs Clarification?}
    ClarCheck -->|Yes| ClarUI[Clarification UI]
    ClarUI --> User
    ClarCheck -->|No| L3[Layer 3: Task Model]
    L3 --> Validate{Valid Model?}
    Validate -->|No| ErrorHandler[Error Handler]
    ErrorHandler --> Fallback[Fallback UI]
    Validate -->|Yes| L4[Layer 4: Component Mapping]
    L4 --> L5[Layer 5: Workspace Composer]
    L5 --> L6[Layer 6: Rendering]
    L6 --> Display[Interactive Workspace]
```

---

## 2. The 6 Core Layers

### Layer 1: User Intent Capture
**Responsibility:** Raw input collection.

**Output:**
```json
{
  "rawIntent": "Show student attendance and fee status together",
  "userRole": "admin",
  "context": { "schoolId": 1, "year": 2024 }
}
```

### Layer 2: Intent Interpretation
**Responsibility:** Semantic extraction with clarification detection.

**Process:**
1. Parse entities and actions
2. Validate against domain vocabulary
3. **Check completeness** → Trigger clarification if needed

**Output (Success):**
```json
{
  "action": "view",
  "entities": ["attendance", "fees"],
  "scope": { "target": "currentStudent" },
  "complete": true
}
```

**Output (Needs Clarification):**
```json
{
  "complete": false,
  "requiresClarification": true,
  "missingParams": ["studentId"],
  "prompt": "Which student? (Enter ID or Name)"
}
```

### Layer 3: Task Model Construction
**Responsibility:** Abstract UI pattern selection with validation.

**Process:**
1. Match intent to task pattern
2. Select abstract UI elements
3. **Validate model structure**

**Output:**
```json
{
  "taskType": "informationAggregation",
  "uiElements": [
    { "type": "abstract_table", "entity": "attendance" },
    { "type": "abstract_card", "entity": "fees" }
  ],
  "dataSources": ["attendanceAPI", "feesAPI"],
  "valid": true
}
```

### Layer 4: Component Mapping
**Responsibility:** Map abstract types to concrete components.

**Output:**
```json
{
  "components": [
    { "id": "c1", "name": "AttendanceTable", "dataSource": "attendanceAPI" },
    { "id": "c2", "name": "FeeSummaryCard", "dataSource": "feesAPI" }
  ]
}
```

### Layer 5: Workspace Composer
**Responsibility:** Layout assembly.

**Output:**
```json
{
  "layout": "twoColumn",
  "regions": { "left": "c1", "right": "c2" }
}
```

### Layer 6: Rendering
**Responsibility:** UI hydration with error boundaries.

**Features:**
- Component-level error boundaries
- Progressive loading
- Fallback skeletons

---

## 3. Clarification Loop Mechanism

### When Triggered
- Missing required parameters (e.g., "Show grades" without specifying student)
- Ambiguous entities (e.g., "attendance" could mean daily or course-specific)
- Multiple valid interpretations

### Implementation

**Layer 2 Enhancement:**
```javascript
function interpretIntent(rawIntent, context) {
  const parsed = parseWithLLM(rawIntent);
  
  // Completeness check
  if (requiresStudentId(parsed) && !context.studentId) {
    return {
      requiresClarification: true,
      missingParams: ['studentId'],
      prompt: "Which student?",
      suggestions: getRecentStudents(context.userId)
    };
  }
  
  return { ...parsed, complete: true };
}
```

**Frontend Handler:**
```jsx
function IntentProcessor({ intent }) {
  if (intent.requiresClarification) {
    return (
      <ClarificationDialog
        prompt={intent.prompt}
        suggestions={intent.suggestions}
        onSubmit={(value) => retryWithContext({ studentId: value })}
      />
    );
  }
  
  return <WorkspaceRenderer layout={intent.workspace} />;
}
```

---

## 4. Error Propagation & Handling

### Error Types & Responses

| Error Type | Layer | Response |
|:---|:---|:---|
| **Parse Failure** | 2 | Show clarification dialog or fallback to dashboard |
| **Invalid Task Model** | 3 | Log error, return default "list view" model |
| **Component Not Found** | 4 | Use generic `<DataTable>` fallback |
| **API Failure** | 6 | Show skeleton with retry button |

### Layer 3 Validation
```javascript
function validateTaskModel(model) {
  const validTypes = ['informationAggregation', 'comparison', 'creation'];
  
  if (!validTypes.includes(model.taskType)) {
    return {
      valid: false,
      error: 'INVALID_TASK_TYPE',
      fallback: { taskType: 'informationAggregation', uiElements: [] }
    };
  }
  
  // Validate data sources exist
  const invalidSources = model.dataSources.filter(ds => !API_REGISTRY[ds]);
  if (invalidSources.length > 0) {
    return {
      valid: false,
      error: 'UNKNOWN_DATA_SOURCE',
      details: invalidSources
    };
  }
  
  return { valid: true, model };
}
```

### Layer 6 Error Boundaries
```jsx
function WorkspaceRegion({ component, dataSource }) {
  return (
    <ErrorBoundary
      fallback={
        <div className="error-card">
          <p>Unable to load {component.name}</p>
          <button onClick={() => retry()}>Retry</button>
        </div>
      }
    >
      <Suspense fallback={<SkeletonCard />}>
        <component.Component dataSource={dataSource} />
      </Suspense>
    </ErrorBoundary>
  );
}
```

---

## 5. Complete Flow Example

### Scenario: Admin requests student overview

**Step 1:** User types "Show student data"

**Step 2:** Layer 2 detects ambiguity
```json
{
  "requiresClarification": true,
  "missingParams": ["studentId"],
  "prompt": "Which student?"
}
```

**Step 3:** User selects "John Doe (ID: 1234)"

**Step 4:** Layer 2 re-processes with context
```json
{
  "action": "view",
  "entities": ["student", "attendance", "fees"],
  "scope": { "studentId": 1234 },
  "complete": true
}
```

**Step 5:** Layer 3 generates task model
```json
{
  "taskType": "informationAggregation",
  "uiElements": [
    { "type": "abstract_card", "entity": "student" },
    { "type": "abstract_table", "entity": "attendance" },
    { "type": "abstract_card", "entity": "fees" }
  ]
}
```

**Step 6:** Layers 4-6 render three-panel workspace

---

## 6. Research Evaluation Metrics

This architecture enables measurement of:

1. **Navigation Reduction**: Clicks saved vs traditional menu navigation
2. **Task Success Rate**: % of intents that produce valid workspaces
3. **Clarification Rate**: % of intents requiring user clarification
4. **Error Recovery Rate**: % of errors gracefully handled without blank screens
5. **Time to Insight**: Seconds from intent to actionable data display

---

## 7. Implementation Checklist

- [ ] Build Layer 1 (Intent Capture UI)
- [ ] Implement Layer 2 (LLM-based Interpreter with clarification logic)
- [ ] Create Layer 3 (Task Model Generator with validation)
- [ ] Build Component Registry (Layer 4)
- [ ] Implement Workspace Composer (Layer 5)
- [ ] Create Dynamic Renderer with Error Boundaries (Layer 6)
- [ ] Add Clarification Dialog UI
- [ ] Implement Error Fallback Mechanisms
- [ ] Create openSIS API wrappers for data sources
- [ ] Build evaluation framework for metrics collection
