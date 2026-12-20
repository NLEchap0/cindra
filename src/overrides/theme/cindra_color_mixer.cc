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

// Lava tokens - docs/superpowers/specs/2026-12-17-lava-ui-design-system.md.
constexpr SkColor kGround = SkColorSetRGB(0x16, 0x12, 0x0F);
constexpr SkColor kPanel = SkColorSetRGB(0x20, 0x1A, 0x16);
constexpr SkColor kPanel2 = SkColorSetRGB(0x1A, 0x15, 0x12);
constexpr SkColor kLine = SkColorSetRGB(0x33, 0x29, 0x1F);
constexpr SkColor kLineStrong = SkColorSetRGB(0x4A, 0x3A, 0x2C);
constexpr SkColor kInk = SkColorSetRGB(0xF2, 0xE9, 0xE1);
constexpr SkColor kMuted = SkColorSetRGB(0x9A, 0x8B, 0x7E);
constexpr SkColor kEmber = SkColorSetRGB(0xFF, 0x7A, 0x45);
constexpr SkColor kDanger = SkColorSetRGB(0xE5, 0x53, 0x3D);
constexpr SkColor kOk = SkColorSetRGB(0x8F, 0xBF, 0x7A);
// Ember at 14% over the panel tone (selection/hover fill), opaque SkColor.
constexpr SkColor kEmberSoftOnPanel = SkColorSetRGB(0x3F, 0x27, 0x1D);

}  // namespace

void AddCindraColorMixer(ui::ColorProvider* provider,
                         const ui::ColorProviderKey& key) {
  ui::ColorMixer& mixer = provider->AddMixer();

  // System accent/focus colors used by Views focus rings (omnibox border,
  // buttons, dialogs): replace Google blue with the Lava ember accent.
  mixer[ui::kColorSysPrimary] = {kEmber};
  mixer[ui::kColorSysStateFocusRing] = {kEmber};
  mixer[ui::kColorSysStateFocusRingInverse] = {kEmber};
  mixer[ui::kColorFocusableBorderFocused] = {kEmber};

  // Window frame, tab strip ground and surfaces.
  mixer[ui::kColorFrameActive] = {kGround};
  mixer[ui::kColorFrameInactive] = {kGround};
  mixer[ui::kColorWindowBackground] = {kGround};
  mixer[ui::kColorFrameCaptionForegroundActive] = {kInk};
  mixer[ui::kColorFrameCaptionForegroundInactive] = {kMuted};
  mixer[kColorFrameCaptionActive] = {kGround};
  mixer[kColorFrameCaptionInactive] = {kGround};

  // Toolbar.
  mixer[kColorToolbar] = {kPanel};
  mixer[kColorToolbarText] = {kInk};
  mixer[kColorToolbarTextDefault] = {kInk};
  mixer[kColorToolbarTextDisabled] = {kMuted};
  mixer[kColorToolbarTextDisabledDefault] = {kMuted};
  mixer[kColorToolbarButtonText] = {kInk};
  mixer[kColorToolbarButtonIcon] = {kInk};
  mixer[kColorToolbarButtonIconDefault] = {kInk};
  mixer[kColorToolbarButtonIconHovered] = {kInk};
  mixer[kColorToolbarButtonIconPressed] = {kEmber};
  mixer[kColorToolbarButtonIconInactive] = {kMuted};
  mixer[kColorToolbarButtonIconDisabled] = {kMuted};
  mixer[kColorToolbarButtonBorder] = {kLine};
  mixer[kColorToolbarButtonBackgroundHighlightedDefault] = {kLine};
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

  // Tab strip.
  mixer[kColorTabBackgroundActiveFrameActive] = {kPanel};
  mixer[kColorTabBackgroundActiveFrameInactive] = {kPanel};
  mixer[kColorDetachedTabBackgroundActiveFrameActive] = {kPanel};
  mixer[kColorTabBackgroundInactiveFrameActive] = {kGround};
  mixer[kColorTabBackgroundInactiveFrameInactive] = {kGround};
  mixer[kColorTabBackgroundInactiveHoverFrameActive] = {kPanel2};
  mixer[kColorTabBackgroundInactiveHoverFrameInactive] = {kPanel2};
  mixer[kColorTabBackgroundSelectedFrameActive] = {kPanel};
  mixer[kColorTabBackgroundSelectedFrameInactive] = {kPanel};
  mixer[kColorTabBackgroundSelectedHoverFrameActive] = {kPanel};
  mixer[kColorTabBackgroundSelectedHoverFrameInactive] = {kPanel};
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
  mixer[kColorTabDiscardRingFrameActive] = {kLineStrong};
  mixer[kColorTabDiscardRingFrameInactive] = {kLineStrong};
  mixer[kColorTabFocusRingActive] = {kEmber};
  mixer[kColorTabFocusRingInactive] = {kEmber};
  mixer[kColorTabCloseButtonFocusRingActive] = {kEmber};
  mixer[kColorTabCloseButtonFocusRingInactive] = {kEmber};
  mixer[kColorTabHoverCardBackground] = {kPanel};
  mixer[kColorTabHoverCardForeground] = {kInk};
  mixer[kColorTabHoverCardSecondaryText] = {kMuted};

  // Omnibox / location bar.
  mixer[kColorLocationBarBackground] = {kPanel2};
  mixer[kColorLocationBarBackgroundHovered] = {kPanel2};
  mixer[kColorLocationBarBorder] = {kLine};
  mixer[kColorLocationBarBorderOpaque] = {kEmber};
  mixer[kColorLocationBarBorderOnMismatch] = {kDanger};
  mixer[kColorLocationBarClearAllButtonIcon] = {kMuted};
  mixer[kColorLocationBarClearAllButtonIconDisabled] = {kLineStrong};
  mixer[kColorOmniboxText] = {kInk};
  mixer[kColorOmniboxTextDimmed] = {kMuted};
  mixer[kColorOmniboxForegroundDisabled] = {kMuted};
  mixer[kColorOmniboxIconBackground] = {kPanel2};
  mixer[kColorOmniboxIconForeground] = {kMuted};
  mixer[kColorOmniboxActionIcon] = {kMuted};
  mixer[kColorOmniboxActionIconHover] = {kInk};
  mixer[kColorOmniboxActionIconInactive] = {kLineStrong};
  mixer[kColorOmniboxResultsBackground] = {kPanel};
  mixer[kColorOmniboxResultsBackgroundHovered] = {kEmberSoftOnPanel};
  mixer[kColorOmniboxResultsBackgroundSelected] = {kEmberSoftOnPanel};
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

  // Bookmark bar.
  mixer[kColorBookmarkBarBackground] = {kPanel};
  mixer[kColorBookmarkBarForeground] = {kInk};
  mixer[kColorBookmarkBarForegroundDisabled] = {kMuted};
  mixer[kColorBookmarkBarSeparator] = {kLine};
  mixer[kColorBookmarkBarSeparatorChromeRefresh] = {kLine};

  // New tab page and content background.
  mixer[kColorNewTabPageBackground] = {kGround};
  mixer[kColorNewTabPageBackgroundOverride] = {kGround};
  mixer[kColorNewTabPageBorder] = {kLine};
  mixer[kColorNewTabPageLink] = {kEmber};
  mixer[kColorNewTabPageFocusRing] = {kEmber};
  mixer[kColorNewTabPageHeader] = {kMuted};

  // Menus, bubbles, dialogs, text fields and tooltips.
  mixer[ui::kColorMenuBackground] = {kPanel};
  mixer[ui::kColorMenuBorder] = {kLine};
  mixer[ui::kColorMenuSeparator] = {kLine};
  mixer[ui::kColorMenuIcon] = {kMuted};
  mixer[ui::kColorMenuIconDisabled] = {kLineStrong};
  mixer[ui::kColorMenuDropmarker] = {kMuted};
  mixer[ui::kColorMenuItemForeground] = {kInk};
  mixer[ui::kColorMenuItemForegroundSecondary] = {kMuted};
  mixer[ui::kColorMenuItemForegroundDisabled] = {kMuted};
  mixer[ui::kColorMenuItemForegroundHighlighted] = {kInk};
  mixer[ui::kColorMenuItemForegroundSelected] = {kInk};
  mixer[ui::kColorMenuItemBackgroundHighlighted] = {kEmberSoftOnPanel};
  mixer[ui::kColorMenuItemBackgroundSelected] = {kEmberSoftOnPanel};
  mixer[ui::kColorMenuSelectionBackground] = {kEmberSoftOnPanel};
  mixer[ui::kColorMenuButtonBackground] = {kPanel};
  mixer[ui::kColorMenuButtonBackgroundSelected] = {kEmberSoftOnPanel};
  mixer[ui::kColorBubbleBackground] = {kPanel};
  mixer[ui::kColorBubbleBorder] = {kLine};
  mixer[ui::kColorBubbleFooterBackground] = {kPanel2};
  mixer[ui::kColorBubbleFooterBorder] = {kLine};
  mixer[ui::kColorDialogBackground] = {kPanel};
  mixer[ui::kColorDialogForeground] = {kInk};
  mixer[ui::kColorTooltipBackground] = {kPanel};
  mixer[ui::kColorTooltipForeground] = {kInk};
  mixer[ui::kColorTextfieldBackground] = {kPanel2};
  mixer[ui::kColorTextfieldBackgroundDisabled] = {kPanel2};
  mixer[ui::kColorTextfieldForeground] = {kInk};
  mixer[ui::kColorTextfieldForegroundDisabled] = {kMuted};
  mixer[ui::kColorTextfieldForegroundLabel] = {kMuted};
  mixer[ui::kColorTextfieldForegroundPlaceholder] = {kMuted};
  mixer[ui::kColorTextfieldOutline] = {kLine};
  mixer[ui::kColorTextfieldOutlineDisabled] = {kLine};
  mixer[ui::kColorTextfieldSelectionBackground] = {kEmberSoftOnPanel};
  mixer[ui::kColorTextfieldSelectionForeground] = {kInk};

  // Status colors used by Chrome surfaces.
  mixer[kColorInfoBarBackground] = {kPanel};
  mixer[kColorInfoBarForeground] = {kInk};
  mixer[kColorInfoBarButtonIcon] = {kMuted};
  mixer[kColorInfoBarButtonIconHovered] = {kInk};
  mixer[kColorInfoBarButtonIconDisabled] = {kLineStrong};
  mixer[kColorInfoBarContentAreaSeparator] = {kLine};
  mixer[kColorDownloadToolbarButtonActive] = {kEmber};
  mixer[kColorDownloadToolbarButtonInactive] = {kInk};
  mixer[kColorDownloadBubbleRowHover] = {kEmberSoftOnPanel};
  mixer[kColorDownloadBubbleInfoBackground] = {kPanel};
  mixer[kColorDownloadBubblePrimaryIcon] = {kInk};
  mixer[kColorDownloadBubbleShowAllDownloadsIcon] = {kMuted};
}
