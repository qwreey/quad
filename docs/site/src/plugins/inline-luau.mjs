// Colours inline code in the docs as Luau, with the same light/dark pair the code blocks use.
// Readers scan by colour: `q.Elem "Frame"` in plain monospace does not read as code at a glance.
// The markdown source stays plain backticks, so GitHub shows it as before; only the site copy is coloured.
// File paths and plain URLs are left alone (they are not code and tokenise badly).
// Astro 7 renders markdown with Satteri, which takes hast plugins rather than rehype plugins; its visitors are
// synchronous, so the shiki highlighter is created once when the config loads.
import { createHighlighter } from 'shiki';
import { defineHastPlugin } from 'satteri';
import { ensureColorContrastOnBackground } from '@expressive-code/core';

const THEMES = { light: 'night-owl-light', dark: 'night-owl' };
const PATH_LIKE = /^(\.{0,2}\/|@[a-z]+\/|[\w.-]+\/)[\w@./-]*$|^[\w.-]+\.(luau|lua|md|mdx|json|toml|ts|mjs|py|sh)$|^https?:\/\//;

// Light inline code sits on --sl-color-gray-6 (src/styles/starlight-theme.css, light block). The raw night-owl-light
// colours measure 3.1-4.3:1 there, and asides tint the background further (down to 2.5:1), so the light colours are
// darkened the way Expressive Code darkens block colours. 6:1 on the paragraph keeps asides above 4.5:1 (measured).
const LIGHT_INLINE_BG = '#f4ebea';
const LIGHT_MIN_CONTRAST = 6;

const highlighter = await createHighlighter({ themes: Object.values(THEMES), langs: ['luau'] });
const lightFixCache = new Map();

function fixLightColor(color) {
	if (!lightFixCache.has(color)) lightFixCache.set(color, ensureColorContrastOnBackground(color, LIGHT_INLINE_BG, LIGHT_MIN_CONTRAST));
	return lightFixCache.get(color);
}

function darkenLightColors(nodes) {
	for (const node of nodes) {
		const style = node.properties?.style;
		if (typeof style !== 'string') continue;
		node.properties.style = style.replace(/--shiki-light:(#[0-9a-fA-F]{3,8})/, (_, color) => `--shiki-light:${fixLightColor(color)}`);
	}
	return nodes;
}

function textOf(node) {
	if (node.children.length !== 1 || node.children[0].type !== 'text') return null;
	return node.children[0].value;
}

// A bare method name such as `:SetIfChanged` has no receiver, so the grammar does not see a method call and
// leaves it plain. It is highlighted as `x:SetIfChanged()` and the added `x` and `()` tokens are dropped again.
const BARE_METHOD = /^:[A-Za-z_]\w*$/;
const RECEIVER = 'x';
const CALL = '()';

function tokenText(node) {
	return node.children?.length === 1 && node.children[0].type === 'text' ? node.children[0].value : null;
}

function highlightLine(text) {
	// shiki wraps the tokens in <pre><code><span class="line">; keep only the token spans
	const root = highlighter.codeToHast(text, { lang: 'luau', themes: THEMES, defaultColor: false });
	return root.children[0]?.children?.[0]?.children?.[0]?.children ?? null;
}

function bareMethodTokens(text) {
	const tokens = highlightLine(RECEIVER + text + CALL);
	if (!tokens || tokens.length < 3) return null;
	if (tokenText(tokens[0]) !== RECEIVER || tokenText(tokens[tokens.length - 1]) !== CALL) return null;
	return tokens.slice(1, -1);
}

function luauTokens(text) {
	const tokens = (BARE_METHOD.test(text) && bareMethodTokens(text)) || highlightLine(text);
	return tokens ? darkenLightColors(tokens) : null;
}

const inlineLuauPlugin = defineHastPlugin({
	name: 'quad-inline-luau',
	element: {
		filter: ['code'],
		visit(node, ctx) {
			const parent = ctx.parent(node);
			if (parent && parent.type === 'element' && parent.tagName === 'pre') return;

			const text = textOf(node);
			if (text === null || PATH_LIKE.test(text.trim())) return;

			const tokens = luauTokens(text);
			if (!tokens) return;

			const className = [...(node.properties?.className ?? []), 'inline-luau'];
			ctx.replaceNode(node, { type: 'element', tagName: 'code', properties: { ...node.properties, className }, children: tokens });
		},
	},
});

/** Astro integration: adds the inline Luau colouring to Satteri's hast plugins. */
export default function inlineLuau() {
	return {
		name: 'quad-inline-luau',
		hooks: {
			'astro:config:setup': ({ config }) => {
				const processor = config.markdown.processor;
				if (processor?.name !== 'satteri') throw new Error('quad-inline-luau: expected the Satteri markdown processor');
				processor.options.hastPlugins.push(inlineLuauPlugin);
			},
		},
	};
}
