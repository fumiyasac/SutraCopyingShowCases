# Kanazawa Walk · 20 photographs

2026-12-29 / v1　全点AI生成。縮小プレビュー・指定寸法・sRGB・ファイル対応を確認。実在する場所や施設の現況との照合、Xcodeビルド、実機表示は未実施。宿・イベントは架空のサンプル。元の生成画像から指定ピクセル数にリサイズ済み。焦点は左上を (0,0)、右下を (1,1) とする推奨位置。

FigmaではJPEGフォルダを使用。XcodeにはKanazawaWalk.xcassetsだけを追加する。アプリターゲットでは Image("garden-pond").resizable().scaledToFill()、Swift PackageのResourcesに含めた場合はパッケージ内から Image("garden-pond", bundle: .module) で参照。フレームを指定してclipped()で切り抜く。装飾用バナーは読み上げを重複させない。

| assetKey | JPEG | 画面 | 比率 | 焦点 x,y | English alt |
|---|---|---|---|---|---|
|garden-pond|[garden-pond.jpg](../JPEG/garden-pond.jpg)|E01・E03 / place-garden|4:3|0.51, 0.71|A stone bridge crosses a still pond beneath green pines.|
|garden-pine|[garden-pine.jpg](../JPEG/garden-pine.jpg)|G01 / place-garden|3:2|0.54, 0.4|A wooden support rests beneath a spreading pine branch.|
|garden-water|[garden-water.jpg](../JPEG/garden-water.jpg)|G01 / place-garden|3:2|0.48, 0.48|A maple leaf floats among ripples on the pond.|
|tea-street|[tea-street.jpg](../JPEG/tea-street.jpg)|E02 / place-street|3:2|0.65, 0.51|Wooden lattice façades line a quiet stone street.|
|food-bowl|[food-bowl.jpg](../JPEG/food-bowl.jpg)|E02 / place-bowl|3:2|0.5, 0.48|Slices of fish and scallions cover a bowl of rice.|
|food-sweet|[food-sweet.jpg](../JPEG/food-sweet.jpg)|E02 / place-sweet|3:2|0.46, 0.53|A flower-shaped sweet sits beside a wooden pick.|
|shop-gold|[shop-gold.jpg](../JPEG/shop-gold.jpg)|E02 / place-gold|3:2|0.52, 0.54|A thin sheet of gold leaf curls above a lacquer tray.|
|shop-pottery|[shop-pottery.jpg](../JPEG/shop-pottery.jpg)|E02 / place-pottery|3:2|0.43, 0.6|Painted porcelain dishes sit on a wooden shelf.|
|stay-townhouse|[stay-townhouse.jpg](../JPEG/stay-townhouse.jpg)|E02 / place-townhouse|3:2|0.55, 0.57|A low table faces a small courtyard through open screens.|
|stay-modern|[stay-modern.jpg](../JPEG/stay-modern.jpg)|E02 / place-modern|3:2|0.5, 0.55|A paper lamp hangs beside a neatly made bed.|
|event-lights|[event-lights.jpg](../JPEG/event-lights.jpg)|E02 / place-lights|3:2|0.42, 0.54|Warm paper lights reflect in a dark canal.|
|event-craft|[event-craft.jpg](../JPEG/event-craft.jpg)|E02 / place-fair|3:2|0.41, 0.66|Ceramics and folded cloth are arranged beneath a canvas awning.|
|story-rain|[story-rain.jpg](../JPEG/story-rain.jpg)|S01 / story-rain · After the Rain|3:2|0.57, 0.65|A dry strip of stone runs beside rain-darkened paving.|
|story-tea|[story-tea.jpg](../JPEG/story-tea.jpg)|S01 / story-tea · The Last Sip|3:2|0.47, 0.52|A little green tea remains in a handmade bowl.|
|story-hands|[story-hands.jpg](../JPEG/story-hands.jpg)|S01 / story-hands · The Edge of a Plate|3:2|0.42, 0.5|A fine brush lies beside a partly painted plate.|
|story-pond|[story-pond.jpg](../JPEG/story-pond.jpg)|S01 / story-pond · The Garden in Reverse|3:2|0.5, 0.48|Pine branches appear upside down in the water.|
|plan-a|[plan-a.jpg](../JPEG/plan-a.jpg)|I01 / plan-a · Tea and Latticework|16:9|0.72, 0.6|A tea bowl stands by a lattice window overlooking a lane.|
|plan-b|[plan-b.jpg](../JPEG/plan-b.jpg)|I01 / plan-b · A Garden and Two Crafts|16:9|0.52, 0.6|A painted dish and gold leaf sit by a garden window.|
|banner-stories|[banner-stories.jpg](../JPEG/banner-stories.jpg)|E01 / Stories|2:1|0.72, 0.74|An indigo notebook lies beside a garden window.|
|banner-plans|[banner-plans.jpg](../JPEG/banner-plans.jpg)|E01 / Itineraries|2:1|0.75, 0.42|A curved path leads to a wooden garden gate.|
