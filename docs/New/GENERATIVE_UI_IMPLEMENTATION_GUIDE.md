[GENERATIVE_UI_IMPLEMENTATION_GUIDE.md](file:///C:/Users/Himavarshith%20Reddy/.gemini/antigravity/brain/13aa1b38-7684-49f3-9431-bf84d9a98cd6/GENERATIVE_UI_IMPLEMENTATION_GUIDE.md)

# Implementation Guide: 6-Layer Generative UI

This guide details the technical implementation of the 6-layer research architecture. Each layer is implemented as a distinct module to ensure clean separation of concerns and measurability.

## 1. Technology Stack

*   **Frontend (Layers 1, 4, 5, 6):** React.js (Single Page Application).
*   **Middleware (Layers 2, 3):** Node.js / Express (The "Orchestrator").
*   **Backend:** openSIS PHP + MySQL (Unchanged Data Source).
*   **AI Engine:** OpenAI API (GPT-4) or Local LLM (Llama 3) for Layer 2 & 3 logic.

---

## 2. Module Implementation Details

### Layer 1: User Intent (Frontend)
**File:** `src/components/IntentBar.jsx`
Responsible for capturing input and bundling context.

```javascript
const captureIntent = (inputText) => {
  return {
    rawIntent: inputText, // "Show attendance and fees"
    context: {
      role: Session.role, // "admin"
      screen: window.location.pathname // "/dashboard"
    },
    timestamp: Date.now()
  };
};

// Send to Middleware
await fetch('/api/generative/interpret', { body: JSON.stringify(intent) });
```

### Layer 2: Interpretation Module (Middleware)
**File:** `server/modules/Interpreter.js`
Uses LLM to extract semantic meaning. Strict JSON output enforcement.

```javascript
/* Prompt Engineering Strategy */
const SYSTEM_PROMPT = `
You remain strictly in the 'Intent Interpretation Layer'.
Extract 'action', 'entities', and 'scope' from the user input.
Valid Entities: ['student', 'attendance', 'fees', 'grades', 'schedule'].
Valid Actions: ['view', 'compare', 'update', 'create'].
Do NOT suggest UI. Do NOT suggest Code. Output pure JSON.
`;

async function interpret(rawIntent) {
  // Call LLM with SYSTEM_PROMPT + rawIntent
  return structuredIntent; // { action: "view", entities: ["attendance", "fees"] }
}
```

### Layer 3: Task Model Constructor (Middleware)
**File:** `server/modules/TaskModeler.js`
**The Research Core:** Converts intent to abstract UI patterns.

```javascript
function constructTaskModel(structuredIntent) {
  const { action, entities } = structuredIntent;
  
  // Rule 1: 'View' + Multiple Entities = Aggregation
  if (action === 'view' && entities.length > 1) {
    return {
      taskType: "informationAggregation",
      uiElements: entities.map(entity => ({
        type: determineAbstractType(entity), // Maps 'attendance' -> 'table'
        entity: entity
      })),
      dataSources: entities.map(e => `${e}API`)
    };
  }
  
  // Rule 2: 'Compare' = SideBySide
  if (action === 'compare') {
    return { taskType: "comparison", ... };
  }
}

function determineAbstractType(entity) {
  // Domain heuristics
  if (entity === 'attendance') return 'abstract_table';
  if (entity === 'fees') return 'abstract_summary_card';
  return 'abstract_list';
}
```

### Layer 4: Component Mapping Engine (Frontend)
**File:** `src/engine/ComponentMapper.js`
Deterministic mapping of Abstract Types to Concrete React Components.

```javascript
import AttendanceTable from '../components/AttendanceTable';
import FeeSummaryCard from '../components/FeeSummaryCard';

const COMPONENT_REGISTRY = {
  'attendance': {
    'abstract_table': AttendanceTable,
    'abstract_card': AttendanceSummary
  },
  'fees': {
    'abstract_summary_card': FeeSummaryCard
  }
};

export function mapToComponents(taskModel) {
  return taskModel.uiElements.map(element => {
    const ConcreteComponent = COMPONENT_REGISTRY[element.entity][element.type];
    return {
      component: ConcreteComponent,
      props: { dataSource: element.entity + "API" }, // "attendanceAPI"
      uid: generateUUID()
    };
  });
}
```

### Layer 5: Workspace Composer (Frontend)
**File:** `src/engine/WorkspaceComposer.js`
Calculates layout based on component count and screen size.

```javascript
export function composeWorkspace(components) {
  // Basic Algorithm
  let layoutType = 'singleColumn';
  
  if (window.innerWidth > 1024) {
    if (components.length === 2) layoutType = 'twoColumn';
    if (components.length > 2) layoutType = 'dashboardGrid';
  }

  return {
    layout: layoutType,
    regions: {
      left: components[0],
      right: components[1]
    }
  };
}
```

### Layer 6: Recursive Renderer (Frontend)
**File:** `src/components/DynamicWorkspace.jsx`
The final visual assembly.

```jsx
const DynamicWorkspace = ({ layoutSpec }) => {
  const { layout, regions } = layoutSpec;

  if (layout === 'twoColumn') {
    return (
      <div className="grid grid-cols-2 gap-4">
        <div className="col-left">
          <regions.left.component {...regions.left.props} />
        </div>
        <div className="col-right">
          <regions.right.component {...regions.right.props} />
        </div>
      </div>
    );
  }
  
  // ... handle other layouts
};
```

---

## 3. Data Integration Strategy

### Connecting to openSIS Data
Each Concrete Component (e.g., `<AttendanceTable />`) is responsible for fetching its own data.
*   **Input:** Implicit context (Student ID from URL or Session).
*   **Mechanism:** Calls the new Generative/Wrapper APIs that query the openSIS MySQL database.

### Schema Pruning for Safety
For the "Interpreter" layer (Layer 2) to work effectively with an LLM, do **not** expose the full 150-table openSIS schema.
*   **Strategy:** Create a high-level "Entity Dictionary" that maps Natural Language terms to specific API endpoints or Table Views.
    *   "Attendance" -> `/api/attendance/summary` (View: `attendance_calendar`)
    *   "Fees" -> `/api/fina/transactions` (View: `fina_transactions`)

This ensures the LLM reasons about *concepts*, not *Foreign Keys*.
