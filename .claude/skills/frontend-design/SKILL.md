---
name: frontend-design
description: 创建高品质、有辨识度的前端界面。当需要设计客户端组件、页面或交互时使用。
license: Complete terms in LICENSE.txt
---

This skill guides creation of distinctive, production-grade frontend interfaces that avoid generic "AI slop" aesthetics. Implement real working code with exceptional attention to aesthetic details and creative choices.

The user provides frontend requirements: a component, page, application, or interface to build. They may include context about the purpose, audience, or technical constraints.

## Design Thinking

Before coding, understand the context and commit to a BOLD aesthetic direction:
- **Purpose**: What problem does this interface solve? Who uses it?
- **Tone**: For AI-Reader, the core tone is **warm, literary, and inviting** — like a cozy reading nook. But individual screens can vary: the reader should feel immersive and minimal, the knowledge graph should feel exploratory and interconnected, the creation workspace should feel productive and inspiring.
- **Constraints**: Material 3 design system, Flutter/Dart, three theme modes (Light/Dark/E-Ink), offline-first data.
- **Differentiation**: What makes this UNFORGETTABLE? For a reading app — the feeling of intellectual companionship, not cold utility.

**CRITICAL**: Choose a clear conceptual direction and execute it with precision.

Then implement working Flutter code that is:
- Production-grade and functional
- Visually striking within the M3 framework
- Cohesive with the AI-Reader emotional design philosophy
- Meticulously refined in typography, spacing, and transitions

## AI-Reader Specific Guidelines

### Emotional Design Principle
Every interface must convey warmth and understanding:
- Empty states tell a story ("你的阅读之旅，从第一本书开始")
- Error states empathize ("AI 走神了，马上回来")
- Loading states reassure ("别急，我在认真读")
- Completion states celebrate ("你又把读过的书变成了自己的东西")

### Typography Excellence
- Reading is the CORE activity — typography must be flawless
- Use M3 TextTheme for the app shell
- Use ReaderTheme (ThemeExtension) for the reading engine
- Chinese text: prefer serif for long-form reading (思源宋体)
- English text: prefer literary serif (Literata / Bookerly)
- Line height 1.8 default, generous paragraph spacing

### Motion & Micro-interactions
- Instant glossary card: 300ms bottom sheet with spring animation
- Deep explain panel: smooth side sheet reveal
- Page turn: left/right swipe with subtle paper-fold effect
- Knowledge graph: node expand/collapse with organic motion
- E-Ink mode: ALL animations disabled — instant state changes only

### Color & Atmosphere
- Use M3 ColorScheme.fromSeed() for dynamic theming
- Reading backgrounds: warm tones (not pure white) for eye comfort
- AI elements: use primary color to distinguish from user content
- Highlights: semi-transparent amber overlay on selected text
- Night mode: true dark (#121212) with reduced blue light

### Spatial Composition
- Reader: full-screen immersion, minimal chrome, generous margins
- Library: grid with breathing room, not cramped thumbnails
- AI Chat: conversational flow with clear turn-taking
- Knowledge Graph: canvas-style with zoom/pan, not constrained to viewport

NEVER use generic AI aesthetics. Every screen should feel designed specifically for the joy of reading and the satisfaction of growing knowledge.

Remember: AI-Reader is not a utility app — it's an intellectual companion. Design accordingly.
