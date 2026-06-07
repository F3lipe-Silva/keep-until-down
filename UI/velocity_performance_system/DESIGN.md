---
name: Velocity Performance System
colors:
  surface: '#121317'
  surface-dim: '#121317'
  surface-bright: '#38393d'
  surface-container-lowest: '#0d0e12'
  surface-container-low: '#1a1b1f'
  surface-container: '#1e1f23'
  surface-container-high: '#292a2e'
  surface-container-highest: '#343539'
  on-surface: '#e3e2e7'
  on-surface-variant: '#c4c9ac'
  inverse-surface: '#e3e2e7'
  inverse-on-surface: '#2f3034'
  outline: '#8e9379'
  outline-variant: '#444933'
  surface-tint: '#abd600'
  primary: '#ffffff'
  on-primary: '#283500'
  primary-container: '#c3f400'
  on-primary-container: '#556d00'
  inverse-primary: '#506600'
  secondary: '#c8c6c5'
  on-secondary: '#313030'
  secondary-container: '#474746'
  on-secondary-container: '#b7b5b4'
  tertiary: '#ffffff'
  on-tertiary: '#5e1700'
  tertiary-container: '#ffdbd0'
  on-tertiary-container: '#b83500'
  error: '#ffb4ab'
  on-error: '#690005'
  error-container: '#93000a'
  on-error-container: '#ffdad6'
  primary-fixed: '#c3f400'
  primary-fixed-dim: '#abd600'
  on-primary-fixed: '#161e00'
  on-primary-fixed-variant: '#3c4d00'
  secondary-fixed: '#e5e2e1'
  secondary-fixed-dim: '#c8c6c5'
  on-secondary-fixed: '#1c1b1b'
  on-secondary-fixed-variant: '#474746'
  tertiary-fixed: '#ffdbd0'
  tertiary-fixed-dim: '#ffb59e'
  on-tertiary-fixed: '#3a0b00'
  on-tertiary-fixed-variant: '#852400'
  background: '#121317'
  on-background: '#e3e2e7'
  surface-variant: '#343539'
typography:
  display-lg:
    fontFamily: Anybody
    fontSize: 48px
    fontWeight: '800'
    lineHeight: 52px
    letterSpacing: -0.04em
  display-lg-mobile:
    fontFamily: Anybody
    fontSize: 36px
    fontWeight: '800'
    lineHeight: 40px
    letterSpacing: -0.04em
  headline-md:
    fontFamily: Anybody
    fontSize: 24px
    fontWeight: '700'
    lineHeight: 32px
    letterSpacing: -0.01em
  body-lg:
    fontFamily: Inter
    fontSize: 18px
    fontWeight: '400'
    lineHeight: 28px
  body-md:
    fontFamily: Inter
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 24px
  label-caps:
    fontFamily: JetBrains Mono
    fontSize: 12px
    fontWeight: '700'
    lineHeight: 16px
    letterSpacing: 0.1em
  stat-lg:
    fontFamily: JetBrains Mono
    fontSize: 32px
    fontWeight: '700'
    lineHeight: 32px
rounded:
  sm: 0.125rem
  DEFAULT: 0.25rem
  md: 0.375rem
  lg: 0.5rem
  xl: 0.75rem
  full: 9999px
spacing:
  base: 4px
  xs: 8px
  sm: 16px
  md: 24px
  lg: 40px
  xl: 64px
  gutter: 16px
  margin-mobile: 20px
  margin-desktop: 80px
---

## Brand & Style
The design system is engineered for high-intensity athletic performance and psychological momentum. It targets runners across the spectrum—from first-time 3km joggers to marathon-bound 10km pros—evoking a sense of kinetic energy and urgent progress.

The aesthetic utilizes **High-Contrast / Bold** principles with a **Modern Dark Mode** foundation. This choice minimizes eye strain during early morning or late-night runs while allowing key performance metrics to "glow" with artificial brilliance. Visuals are aggressive, utilizing heavy weight typography and high-saturation accents to simulate the adrenaline of a starting line. The emotional response is one of empowerment, focus, and unrelenting forward motion.

## Colors
The palette is built on "Volt" (Neon Green) as the primary driver, symbolizing energy and "go" signals. 

- **Primary (#CCFF00):** Used for primary actions, progress bars, and active state indicators. It must maintain maximum saturation to contrast against the dark base.
- **Secondary (#1A1A1A):** The deep charcoal surface color. It provides a more sophisticated, depth-rich alternative to pure black, reducing "smearing" on OLED screens during movement.
- **Tertiary (#FF4D00):** "Heat Orange," used sparingly for high-alert data, heart rate zones, or "breaking records" notifications.
- **Neutral:** A range of cool greys used for secondary text and non-interactive iconography to maintain clear information hierarchy.

## Typography
Typography is a critical performance indicator in this design system. We use a three-tier font strategy:

1.  **Anybody:** A variable, expressive font used for headlines and large "Display" moments. It conveys speed and modern athleticism.
2.  **Inter:** A clean, systematic sans-serif for body copy and instructional text, ensuring maximum legibility while the user is in motion.
3.  **JetBrains Mono:** A technical, monospaced font reserved for "Data Layers"—distance, pace, and time. The fixed width prevents "jittering" layouts as numbers rapidly change during a run.

All headlines should lean into tighter letter-spacing to feel more compact and "packed" with power.

## Layout & Spacing
The layout follows a **Fluid Grid** model optimized for high-glanceability. 

- **Mobile (Default):** A 4-column system with 20px margins. Content is stacked vertically in "performance blocks" to allow for easy thumb-tapping while jogging.
- **Desktop/Tablet:** A 12-column system. Dashboards utilize a "Command Center" layout where the primary map or progress graph spans 8 columns, and secondary stats occupy the remaining 4.
- **Rhythm:** All spacing is based on a 4px baseline grid. Use `lg` (40px) spacing to separate major training sections (e.g., between the "Current Plan" and "Recent Activity").

## Elevation & Depth
In this dark-mode environment, depth is achieved through **Tonal Layers** and **Subtle Glows** rather than traditional shadows.

- **Level 0 (Base):** The deepest background color (#0D0D0D).
- **Level 1 (Surface):** The secondary color (#1A1A1A) used for cards and containers.
- **Level 2 (Active):** Surfaces that are interactive or "In-Progress" utilize a 1px inner border of the Primary color or a very low-opacity "Volt" glow (5-10% alpha) to appear as if they are backlit.
- **Overlays:** Modals use a heavy backdrop blur (20px) to maintain the energetic color bleed from the background while focusing the user on the specific task.

## Shapes
The design system uses a **Soft (Level 1)** roundedness profile. 

This creates a "technical gear" feel—reminiscent of fitness trackers and carbon-fiber plates. While pure sharp corners feel too brutalist/stationary, and full pills feel too "lifestyle/soft," the 0.25rem to 0.75rem radius strikes a balance between precision engineering and modern UI.

- **Buttons:** 4px (Soft) radius for a rugged, sturdy appearance.
- **Progress Trackers:** 2px radius for inner bars to maintain a sharp, data-driven look.
- **Cards:** 12px (rounded-xl) to frame activity content clearly.

## Components
- **Primary Action (Start Workout):** A full-width button using the Primary Neon color with black text. On hover/active, it should exhibit a subtle outer glow.
- **Progress Bars:** Dual-layered. A dark track with a high-contrast Neon Green fill. For "Beginner to Pro" milestones, use segmented progress bars (divided into 3k, 5k, 8k, 10k chunks).
- **Activity Cards:** Level 1 surfaces. Key stats (Pace/Time) use JetBrains Mono. Use small Sparkline charts to show elevation or heart rate trends.
- **Milestone Chips:** Small, high-contrast badges (e.g., "5K ACHIEVED") using `label-caps` typography and a Tertiary Orange border.
- **Data Inputs:** Dark fields with a Primary color bottom-border that glows when focused, emphasizing the "input" of the runner's data.
- **Training Journey Map:** A vertical or horizontal timeline using thick lines (4px) and circular nodes to represent the 3km-10km progression.