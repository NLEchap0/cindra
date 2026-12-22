// Copyright 2026 The Cindra Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

#include "chrome/browser/ui/color/cindra_color_mixer.h"

#include "chrome/browser/ui/color/chrome_color_id.h"
#include "third_party/skia/include/core/SkColor.h"
#include "ui/color/color_id.h"
#include "ui/color/color_mixer.h"
#include "ui/color/color_provider.h"
#include "ui/color/color_provider_key.h"
#include "ui/color/color_recipe.h"

namespace {

// Lava tokens. Keep in sync with
// src/overrides/new_tab_page/cindra_ntp.css and
// docs/superpowers/specs/2026-12-17-lava-ui-design-system.md.

// Surfaces: a warm neutral ramp (never pure black) so elevation is expressed
// by tone steps and raised levels get lighter.
constexpr SkColor kGround = SkColorSetRGB(0x16, 0x12, 0x0F);
constexpr SkColor kPanel2 = SkColorSetRGB(0x1A, 0x15, 0x12);
constexpr SkColor kPanel = SkColorSetRGB(0x20, 0x1A, 0x16);
constexpr SkColor kPanel3 = SkColorSetRGB(0x27, 0x1F, 0x1A);
constexpr SkColor kPanel4 = SkColorSetRGB(0x2E, 0x24, 0x1E);

// Lines. kLine is a decorative hairline; kLineControl reaches 3:1 against
// every surface and is used for interactive outlines and checkboxes.
constexpr SkColor kLine = SkColorSetRGB(0x33, 0x29, 0x1F);
constexpr SkColor kLineStrong = SkColorSetRGB(0x4A, 0x3A, 0x2C);
constexpr SkColor kLineControl = SkColorSetRGB(0x85, 0x70, 0x5C);

// Text: ink and muted stay above 4.5:1 on every surface.
constexpr SkColor kInk = SkColorSetRGB(0xF2, 0xE9, 0xE1);
constexpr SkColor kMuted = SkColorSetRGB(0xA9, 0x9B, 0x8D);
constexpr SkColor kDisabled = SkColorSetRGB(0x78, 0x6A, 0x5E);

// Ember: action, focus and live state. Text placed on ember is always ground.
constexpr SkColor kEmber = SkColorSetRGB(0xFF, 0x7A, 0x45);
constexpr SkColor kEmberDeep = SkColorSetRGB(0xA8, 0x43, 0x1F);
constexpr SkColor kEmberSoftOnPanel = SkColorSetRGB(0x3F, 0x27, 0x1D);
constexpr SkColor kEmberSelectedOnPanel = SkColorSetRGB(0x45, 0x29, 0x1E);

// Supporting accents and semantic status colors.
constexpr SkColor kSand = SkColorSetRGB(0xD9, 0xB9, 0x9E);
constexpr SkColor kGold = SkColorSetRGB(0xE9, 0xC4, 0x6A);
constexpr SkColor kBronzeContainer = SkColorSetRGB(0x3A, 0x2A, 0x20);
constexpr SkColor kDanger = SkColorSetRGB(0xFF, 0x74, 0x68);
constexpr SkColor kDangerContainer = SkColorSetRGB(0x47, 0x21, 0x1E);
constexpr SkColor kOk = SkColorSetRGB(0xA3, 0xD2, 0x8D);
constexpr SkColor kScrimBase = SkColorSetRGB(0x0A, 0x08, 0x06);

}  // namespace

void AddCindraColorMixer(ui::ColorProvider* provider,
                         const ui::ColorProviderKey& key) {
  ui::ColorMixer& mixer = provider->AddMixer();

  // ---------------------------------------------------------------------------
  // Material 3 system roles. Mapping the whole role set keeps Settings,
  // dialogs, bubbles and WebUI surfaces on the same warm Lava dark scheme and
  // guarantees the paired "on" colors keep accessible contrast.
  // ---------------------------------------------------------------------------
  mixer[ui::kColorSysPrimary] = {kEmber};
  mixer[ui::kColorSysOnPrimary] = {kGround};
  mixer[ui::kColorSysPrimaryContainer] = {kEmberSoftOnPanel};
  mixer[ui::kColorSysOnPrimaryContainer] = {kInk};

  mixer[ui::kColorSysSecondary] = {kSand};
  mixer[ui::kColorSysOnSecondary] = {kGround};
  mixer[ui::kColorSysSecondaryContainer] = {kBronzeContainer};
  mixer[ui::kColorSysOnSecondaryContainer] = {kInk};

  mixer[ui::kColorSysTertiary] = {kGold};
  mixer[ui::kColorSysOnTertiary] = {kGround};
  mixer[ui::kColorSysTertiaryContainer] = {kPanel3};
  mixer[ui::kColorSysOnTertiaryContainer] = {kInk};

  mixer[ui::kColorSysError] = {kDanger};
  mixer[ui::kColorSysOnError] = {kGround};
  mixer[ui::kColorSysErrorContainer] = {kDangerContainer};
  mixer[ui::kColorSysOnErrorContainer] = {kInk};

  mixer[ui::kColorSysOnSurface] = {kInk};
  mixer[ui::kColorSysOnSurfaceVariant] = {kMuted};
  mixer[ui::kColorSysOutline] = {kLineControl};
  mixer[ui::kColorSysSurfaceVariant] = {kPanel2};

  mixer[ui::kColorSysWhite] = {kInk};

  mixer[ui::kColorSysInversePrimary] = {kEmberDeep};
  mixer[ui::kColorSysInverseOnSurface] = {kGround};
  mixer[ui::kColorSysInverseSurface] = {kInk};
  mixer[ui::kColorSysInverseSurfacePrimary] = {kInk};

  mixer[ui::kColorSysSurface] = {kGround};
  mixer[ui::kColorSysSurfaceNumberedForeground] = {kSand};
  mixer[ui::kColorSysSurface1] = {kGround};
  mixer[ui::kColorSysSurface2] = {kPanel2};
  mixer[ui::kColorSysSurface3] = {kPanel};
  mixer[ui::kColorSysSurface4] = {kPanel3};
  mixer[ui::kColorSysSurface5] = {kPanel4};
  mixer[ui::kColorSysSurfaceContainerLowest] = {kGround};
  mixer[ui::kColorSysSurfaceContainerLow] = {kPanel2};
  mixer[ui::kColorSysSurfaceContainer] = {kPanel};
  mixer[ui::kColorSysSurfaceContainerHigh] = {kPanel3};
  mixer[ui::kColorSysSurfaceContainerHighest] = {kPanel4};
  mixer[ui::kColorSysBase] = {kGround};
  mixer[ui::kColorSysBaseContainer] = {kPanel};
  mixer[ui::kColorSysBaseContainerElevated] = {kPanel3};
  mixer[ui::kColorSysBaseContainerOnSurface] = {kPanel3};
  mixer[ui::kColorSysSurfaceSection] = {kPanel};

  mixer[ui::kColorSysHeader] = {kGround};
  mixer[ui::kColorSysHeaderInactive] = {kGround};
  mixer[ui::kColorSysHeaderContainer] = {kPanel2};
  mixer[ui::kColorSysHeaderContainerInactive] = {kPanel2};
  mixer[ui::kColorSysOnHeaderDivider] = {kLine};
  mixer[ui::kColorSysOnHeaderDividerInactive] = {kLine};
  mixer[ui::kColorSysOnHeaderPrimary] = {kInk};
  mixer[ui::kColorSysOnHeaderPrimaryInactive] = {kMuted};

  mixer[ui::kColorSysOnSurfaceSecondary] = {kMuted};
  mixer[ui::kColorSysOnSurfaceSubtle] = {kMuted};
  mixer[ui::kColorSysOnSurfacePrimary] = {kInk};
  mixer[ui::kColorSysOnSurfacePrimaryInactive] = {kMuted};

  mixer[ui::kColorSysTonalContainer] = {kEmberSoftOnPanel};
  mixer[ui::kColorSysOnTonalContainer] = {kInk};
  mixer[ui::kColorSysBaseTonalContainer] = {kPanel3};
  mixer[ui::kColorSysOnBaseTonalContainer] = {kInk};
  mixer[ui::kColorSysTonalOutline] = {kLineControl};
  mixer[ui::kColorSysNeutralOutline] = {kLineControl};
  mixer[ui::kColorSysNeutralContainer] = {kPanel2};
  mixer[ui::kColorSysDivider] = {kLine};

  mixer[ui::kColorSysStateHoverOnProminent] = {SkColorSetA(kGround, 0x1A)};
  mixer[ui::kColorSysStateHoverOnSubtle] = {SkColorSetA(kInk, 0x14)};
  mixer[ui::kColorSysStateRippleNeutralOnProminent] = {
      SkColorSetA(kGround, 0x1F)};
  mixer[ui::kColorSysStateRippleNeutralOnSubtle] = {
      SkColorSetA(kInk, 0x29)};
  mixer[ui::kColorSysStateRipplePrimary] = {SkColorSetA(kEmber, 0x52)};
  mixer[ui::kColorSysStateFocusRing] = {kEmber};
  mixer[ui::kColorSysStateFocusRingInverse] = {kEmberDeep};
  mixer[ui::kColorSysStateTextHighlight] = {kEmber};
  mixer[ui::kColorSysStateOnTextHighlight] = {kGround};
  mixer[ui::kColorSysStateFocusHighlight] = {SkColorSetA(kInk, 0x1F)};
  mixer[ui::kColorSysStateDisabled] = {kDisabled};
  mixer[ui::kColorSysStateDisabledContainer] = {kLine};
  mixer[ui::kColorSysStateHoverDimBlendProtection] = {
      SkColorSetA(kInk, 0x1A)};
  mixer[ui::kColorSysStateHoverBrightBlendProtection] = {
      SkColorSetA(kInk, 0x29)};
  mixer[ui::kColorSysStateInactiveRing] = {kLineControl};
  mixer[ui::kColorSysStateScrim] = {SkColorSetA(kScrimBase, 0xCC)};
  mixer[ui::kColorSysStateOnHeaderHover] = {kInk};
  mixer[ui::kColorSysStateHeaderHover] = {kPanel3};
  mixer[ui::kColorSysStateHeaderHoverInactive] = {kPanel2};
  mixer[ui::kColorSysStateHeaderSelect] = {SkColorSetA(kPanel, 0xCC)};
  mixer[ui::kColorSysStateHover] = {SkColorSetA(kInk, 0x14)};
  mixer[ui::kColorSysStateFocus] = {SkColorSetA(kInk, 0x1E)};
  mixer[ui::kColorSysStatePressed] = {SkColorSetA(kInk, 0x1E)};
  mixer[ui::kColorSysShadow] = {SkColorSetA(kScrimBase, 0x80)};
  mixer[ui::kColorSysGradientPrimary] = {kPanel3};
  mixer[ui::kColorSysGradientTertiary] = {kBronzeContainer};
  mixer[ui::kColorSysOmniboxContainer] = {kPanel2};

  // ---------------------------------------------------------------------------
  // Window frame, tab strip and toolbar.
  // ---------------------------------------------------------------------------
  mixer[ui::kColorFocusableBorderFocused] = {kEmber};

  mixer[ui::kColorFrameActive] = {kGround};
  mixer[ui::kColorFrameInactive] = {kGround};
  mixer[ui::kColorWindowBackground] = {kGround};
  mixer[ui::kColorFrameCaptionForegroundActive] = {kInk};
  mixer[ui::kColorFrameCaptionForegroundInactive] = {kMuted};
  mixer[kColorFrameCaptionActive] = {kGround};
  mixer[kColorFrameCaptionInactive] = {kGround};
  // Lava caption controls: warm hairlines, ink glyphs and a danger close
  // button instead of the system accent/pure white/black defaults.
  mixer[kColorAccentBorderActive] = {kLine};
  mixer[kColorAccentBorderInactive] = {kLine};
  mixer[kColorCaptionForegroundActive] = {kInk};
  mixer[kColorCaptionForegroundInactive] = {kMuted};
  mixer[kColorCaptionButtonForegroundActive] = {kInk};
  mixer[kColorCaptionButtonForegroundInactive] = {kMuted};
  mixer[kColorCaptionButtonOnToolbar] = {kInk};
  mixer[kColorCaptionCloseButtonBackgroundHovered] = {kDanger};
  mixer[kColorCaptionCloseButtonForegroundHovered] = {kGround};

  // Toolbar.
  mixer[kColorToolbar] = {kPanel};
  mixer[kColorToolbarText] = {kInk};
  mixer[kColorToolbarTextDefault] = {kInk};
  mixer[kColorToolbarTextDisabled] = {kDisabled};
  mixer[kColorToolbarTextDisabledDefault] = {kDisabled};
  mixer[kColorToolbarButtonText] = {kInk};
  mixer[kColorToolbarButtonIcon] = {kInk};
  mixer[kColorToolbarButtonIconDefault] = {kInk};
  mixer[kColorToolbarButtonIconHovered] = {kInk};
  mixer[kColorToolbarButtonIconPressed] = {kEmber};
  mixer[kColorToolbarButtonIconInactive] = {kMuted};
  mixer[kColorToolbarButtonIconDisabled] = {kDisabled};
  mixer[kColorToolbarButtonBorder] = {kLineControl};
  mixer[kColorToolbarButtonBackgroundHighlightedDefault] = {kPanel4};
  mixer[kColorToolbarActionItemEngaged] = {kEmber};
  mixer[kColorToolbarFocusRing] = {kEmber};
  mixer[kColorToolbarSeparator] = {kLine};
  mixer[kColorToolbarSeparatorDefault] = {kLine};
  mixer[kColorToolbarTopSeparatorFrameActive] = {kLine};
  mixer[kColorToolbarTopSeparatorFrameInactive] = {kLine};
  mixer[kColorToolbarContentAreaSeparator] = {kLine};
  mixer[kColorToolbarInkDrop] = {kLine};
  mixer[kColorToolbarInkDropHover] = {kLineStrong};
  mixer[kColorToolbarInkDropRipple] = {kEmberSoftOnPanel};
  mixer[kColorToolbarExtensionSeparatorEnabled] = {kLine};
  mixer[kColorToolbarExtensionSeparatorDisabled] = {kLine};
  mixer[kColorToolbarBackgroundSubtleEmphasis] = {kPanel2};
  mixer[kColorToolbarBackgroundSubtleEmphasisHovered] = {kPanel3};

  // Tab strip. The active tab shares the toolbar tone so it reads as one
  // continuous surface; inactive tabs sit on the ground.
  mixer[kColorTabBackgroundActiveFrameActive] = {kPanel};
  mixer[kColorTabBackgroundActiveFrameInactive] = {kPanel};
  mixer[kColorDetachedTabBackgroundActiveFrameActive] = {kPanel};
  mixer[kColorTabBackgroundInactiveFrameActive] = {kGround};
  mixer[kColorTabBackgroundInactiveFrameInactive] = {kGround};
  mixer[kColorTabBackgroundInactiveHoverFrameActive] = {kPanel3};
  mixer[kColorTabBackgroundInactiveHoverFrameInactive] = {kPanel3};
  mixer[kColorTabBackgroundSelectedFrameActive] = {kPanel};
  mixer[kColorTabBackgroundSelectedFrameInactive] = {kPanel};
  mixer[kColorTabBackgroundSelectedHoverFrameActive] = {kPanel3};
  mixer[kColorTabBackgroundSelectedHoverFrameInactive] = {kPanel3};
  mixer[kColorTabForegroundActiveFrameActive] = {kInk};
  mixer[kColorTabForegroundActiveFrameInactive] = {kInk};
  mixer[kColorTabForegroundInactiveFrameActive] = {kMuted};
  mixer[kColorTabForegroundInactiveFrameInactive] = {kMuted};
  mixer[kColorTabForegroundInactiveHoverFrameActive] = {kInk};
  mixer[kColorTabForegroundInactiveHoverFrameInactive] = {kInk};
  mixer[kColorTabStrokeFrameActive] = {kLine};
  mixer[kColorTabStrokeFrameInactive] = {kLine};
  mixer[kColorTabDividerFrameActive] = {kLine};
  mixer[kColorTabDividerFrameInactive] = {kLine};
  mixer[kColorTabDiscardRingFrameActive] = {kLineControl};
  mixer[kColorTabDiscardRingFrameInactive] = {kLineControl};
  mixer[kColorTabFocusRingActive] = {kEmber};
  mixer[kColorTabFocusRingInactive] = {kEmber};
  mixer[kColorTabCloseButtonFocusRingActive] = {kEmber};
  mixer[kColorTabCloseButtonFocusRingInactive] = {kEmber};
  mixer[kColorTabHoverCardBackground] = {kPanel3};
  mixer[kColorTabHoverCardForeground] = {kInk};
  mixer[kColorTabHoverCardSecondaryText] = {kMuted};

  // ---------------------------------------------------------------------------
  // Omnibox and results.
  // ---------------------------------------------------------------------------
  mixer[kColorLocationBarBackground] = {kPanel2};
  mixer[kColorLocationBarBackgroundHovered] = {kPanel3};
  mixer[kColorLocationBarBorder] = {kLineControl};
  mixer[kColorLocationBarBorderOpaque] = {kLineControl};
  mixer[kColorLocationBarBorderOnMismatch] = {kDanger};
  mixer[kColorLocationBarClearAllButtonIcon] = {kMuted};
  mixer[kColorLocationBarClearAllButtonIconDisabled] = {kDisabled};
  mixer[kColorOmniboxText] = {kInk};
  mixer[kColorOmniboxTextDimmed] = {kMuted};
  mixer[kColorOmniboxForegroundDisabled] = {kDisabled};
  mixer[kColorOmniboxIconBackground] = {kPanel2};
  mixer[kColorOmniboxIconForeground] = {kMuted};
  mixer[kColorOmniboxActionIcon] = {kMuted};
  mixer[kColorOmniboxActionIconHover] = {kInk};
  mixer[kColorOmniboxActionIconInactive] = {kLineControl};
  mixer[kColorOmniboxResultsBackground] = {kPanel};
  mixer[kColorOmniboxResultsBackgroundHovered] = {kEmberSoftOnPanel};
  mixer[kColorOmniboxResultsBackgroundSelected] = {kEmberSelectedOnPanel};
  mixer[kColorOmniboxResultsTextSelected] = {kInk};
  mixer[kColorOmniboxResultsTextDimmed] = {kMuted};
  mixer[kColorOmniboxResultsTextDimmedSelected] = {kMuted};
  mixer[kColorOmniboxResultsTextSecondary] = {kMuted};
  mixer[kColorOmniboxResultsTextSecondarySelected] = {kMuted};
  mixer[kColorOmniboxResultsTextAnswer] = {kInk};
  mixer[kColorOmniboxResultsTextPositive] = {kOk};
  mixer[kColorOmniboxResultsTextPositiveSelected] = {kOk};
  mixer[kColorOmniboxResultsTextNegative] = {kDanger};
  mixer[kColorOmniboxResultsTextNegativeSelected] = {kDanger};
  mixer[kColorOmniboxResultsUrl] = {kMuted};
  mixer[kColorOmniboxResultsUrlSelected] = {kInk};
  mixer[kColorOmniboxResultsIcon] = {kMuted};
  mixer[kColorOmniboxResultsIconSelected] = {kInk};
  mixer[kColorOmniboxResultsIconHovered] = {kInk};
  mixer[kColorOmniboxResultsButtonIcon] = {kMuted};
  mixer[kColorOmniboxResultsButtonIconSelected] = {kInk};
  mixer[kColorOmniboxResultsButtonBorder] = {kLine};
  mixer[kColorOmniboxResultsFocusIndicator] = {kEmber};
  mixer[kColorOmniboxSelectionBackground] = {kEmberSoftOnPanel};
  mixer[kColorOmniboxSelectionForeground] = {kInk};
  mixer[kColorOmniboxSecurityChipSecure] = {kOk};
  mixer[kColorOmniboxSecurityChipDefault] = {kMuted};
  mixer[kColorOmniboxSecurityChipDangerous] = {kDanger};
  mixer[kColorOmniboxSecurityChipText] = {kMuted};
  mixer[kColorOmniboxBubbleOutline] = {kLine};
  mixer[kColorOmniboxKeywordSelected] = {kEmber};
  mixer[kColorOmniboxKeywordSeparator] = {kLineStrong};

  // ---------------------------------------------------------------------------
  // Bookmark bar, new tab page and content background.
  // ---------------------------------------------------------------------------
  mixer[kColorBookmarkBarBackground] = {kPanel};
  mixer[kColorBookmarkBarForeground] = {kInk};
  mixer[kColorBookmarkBarForegroundDisabled] = {kDisabled};
  mixer[kColorBookmarkBarSeparator] = {kLine};
  mixer[kColorBookmarkBarSeparatorChromeRefresh] = {kLine};

  mixer[kColorNewTabPageBackground] = {kGround};
  mixer[kColorNewTabPageBackgroundOverride] = {kGround};
  mixer[kColorNewTabPageBorder] = {kLine};
  mixer[kColorNewTabPageLink] = {kEmber};
  mixer[kColorNewTabPageFocusRing] = {kEmber};
  mixer[kColorNewTabPageHeader] = {kMuted};

  // ---------------------------------------------------------------------------
  // Menus, bubbles, dialogs, text fields and tooltips.
  // ---------------------------------------------------------------------------
  mixer[ui::kColorMenuBackground] = {kPanel};
  mixer[ui::kColorMenuBorder] = {kLine};
  mixer[ui::kColorMenuSeparator] = {kLine};
  mixer[ui::kColorMenuIcon] = {kMuted};
  mixer[ui::kColorMenuIconDisabled] = {kDisabled};
  mixer[ui::kColorMenuDropmarker] = {kMuted};
  mixer[ui::kColorMenuItemForeground] = {kInk};
  mixer[ui::kColorMenuItemForegroundSecondary] = {kMuted};
  mixer[ui::kColorMenuItemForegroundDisabled] = {kDisabled};
  mixer[ui::kColorMenuItemForegroundHighlighted] = {kInk};
  mixer[ui::kColorMenuItemForegroundSelected] = {kInk};
  mixer[ui::kColorMenuItemBackgroundHighlighted] = {kEmberSoftOnPanel};
  mixer[ui::kColorMenuItemBackgroundSelected] = {kEmberSelectedOnPanel};
  mixer[ui::kColorMenuSelectionBackground] = {kEmberSoftOnPanel};
  mixer[ui::kColorMenuButtonBackground] = {kPanel};
  mixer[ui::kColorMenuButtonBackgroundSelected] = {kEmberSoftOnPanel};
  mixer[ui::kColorBubbleBackground] = {kPanel};
  mixer[ui::kColorBubbleBorder] = {kLine};
  mixer[ui::kColorBubbleFooterBackground] = {kPanel2};
  mixer[ui::kColorBubbleFooterBorder] = {kLine};
  mixer[ui::kColorDialogBackground] = {kPanel};
  mixer[ui::kColorDialogForeground] = {kInk};
  mixer[ui::kColorTooltipBackground] = {kPanel3};
  mixer[ui::kColorTooltipForeground] = {kInk};
  mixer[ui::kColorTextfieldBackground] = {kPanel2};
  mixer[ui::kColorTextfieldBackgroundDisabled] = {kPanel2};
  mixer[ui::kColorTextfieldForeground] = {kInk};
  mixer[ui::kColorTextfieldForegroundDisabled] = {kDisabled};
  mixer[ui::kColorTextfieldForegroundLabel] = {kMuted};
  mixer[ui::kColorTextfieldForegroundPlaceholder] = {kMuted};
  mixer[ui::kColorTextfieldOutline] = {kLineControl};
  mixer[ui::kColorTextfieldOutlineDisabled] = {kLine};
  mixer[ui::kColorTextfieldSelectionBackground] = {kEmberSoftOnPanel};
  mixer[ui::kColorTextfieldSelectionForeground] = {kInk};

  // ---------------------------------------------------------------------------
  // Status and info surfaces.
  // ---------------------------------------------------------------------------
  mixer[kColorInfoBarBackground] = {kPanel};
  mixer[kColorInfoBarForeground] = {kInk};
  mixer[kColorInfoBarButtonIcon] = {kMuted};
  mixer[kColorInfoBarButtonIconHovered] = {kInk};
  mixer[kColorInfoBarButtonIconDisabled] = {kDisabled};
  mixer[kColorInfoBarContentAreaSeparator] = {kLine};
  mixer[kColorDownloadToolbarButtonActive] = {kEmber};
  mixer[kColorDownloadToolbarButtonInactive] = {kInk};
  mixer[kColorDownloadBubbleRowHover] = {kEmberSoftOnPanel};
  mixer[kColorDownloadBubbleInfoBackground] = {kPanel};
  mixer[kColorDownloadBubblePrimaryIcon] = {kInk};
  mixer[kColorDownloadBubbleShowAllDownloadsIcon] = {kMuted};
}
