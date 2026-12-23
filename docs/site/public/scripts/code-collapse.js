// A block with several folded ranges (collapse={...} on its fence) would need one click per range to
// read in full, and the plugin's default style cannot fold again. Opening any range opens them all,
// and a button under the block folds them back without moving what the reader is looking at.
(() => {
	const style = document.createElement('style');
	style.textContent = `
		.code-refold {
			display: block; width: 100%; margin: 0; padding: 0.3rem 0.75rem; cursor: pointer;
			font: inherit; font-size: var(--sl-text-xs); text-align: center;
			color: var(--sl-color-gray-3); background: transparent;
			border: 1px solid var(--sl-color-gray-5); border-top: 0; border-radius: 0 0 0.4rem 0.4rem;
		}
		.code-refold:hover { color: var(--sl-color-white); }
		.code-refold[hidden] { display: none; }
	`;

	const setup = () => {
		document.head.appendChild(style);
		for (const figure of document.querySelectorAll('.expressive-code figure')) {
			const sections = [...figure.querySelectorAll('details.ec-section')];
			if (sections.length === 0) continue;

			const refold = document.createElement('button');
			refold.type = 'button';
			refold.className = 'code-refold';
			refold.textContent = '다시 접기';
			refold.hidden = true;
			figure.after(refold);

			const setAll = (open) => {
				for (const section of sections) section.open = open;
				refold.hidden = !open;
			};
			for (const section of sections) {
				section.addEventListener('toggle', () => {
					if (section.open) setAll(true);
				});
			}
			refold.addEventListener('click', () => {
				// Folding removes height above the button, so everything below would jump up under the
				// reader. Scroll by the same amount: the text under the block stays where it was. The browser's
				// own scroll anchoring corrects some of these cases and not others, so it is switched
				// off for this one layout; with both active the page moves twice as far.
				const root = document.documentElement;
				const anchoring = root.style.overflowAnchor;
				root.style.overflowAnchor = 'none';

				// Measured on the block's wrapper, not on the button: the button hides itself on this
				// click and a hidden element reports a position of 0.
				const block = refold.parentElement;
				const before = block.getBoundingClientRect().bottom;
				setAll(false);
				const moved = block.getBoundingClientRect().bottom - before;
				if (moved !== 0) window.scrollBy({ top: moved, behavior: 'instant' });

				requestAnimationFrame(() => {
					root.style.overflowAnchor = anchoring;
				});
			});
		}
	};

	if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', setup);
	else setup();
})();
