// starlight-quiz scrolls its results panel into view when the last quiz on a page is answered,
// which pushes the explanation of the quiz just answered off the screen. The plugin has no option
// for it, so the panel's own scrollIntoView ignores that one call.
(() => {
	const RESULTS_ELEMENT = 'sl-quiz-results';

	customElements.whenDefined(RESULTS_ELEMENT).then(() => {
		const proto = customElements.get(RESULTS_ELEMENT).prototype;
		const scrollIntoView = proto.scrollIntoView;

		proto.scrollIntoView = function (options) {
			// Only the completion scroll centers the panel; the progress badge uses block: 'start'
			if (options && options.block === 'center') return;
			scrollIntoView.call(this, options);
		};
	});
})();
