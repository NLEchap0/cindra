// Copyright 2026 The Cindra Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

#ifndef CHROME_BROWSER_UI_COLOR_CINDRA_COLOR_MIXER_H_
#define CHROME_BROWSER_UI_COLOR_CINDRA_COLOR_MIXER_H_

#include "ui/color/color_provider_key.h"

namespace ui {
class ColorProvider;
}

// Adds the Cindra "Lava" palette (warm dark ground, ember accent) on top of the
// stock Chrome color pipeline. Applied last so the native Views surface uses
// Cindra colors in both light and dark system themes.
void AddCindraColorMixer(ui::ColorProvider* provider,
                         const ui::ColorProviderKey& key);

#endif  // CHROME_BROWSER_UI_COLOR_CINDRA_COLOR_MIXER_H_
