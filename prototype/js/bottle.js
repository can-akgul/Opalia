// İksir şişesi. Dört farklı silüet, rengi ayırt edemeyenler için ikinci bir işarettir.
import { hexToLch, lchToHex } from './palette.js';
const BODY = [
  'M25 22V35C15 39 7 48 7 61C7 78 18 88 32 88S57 78 57 61C57 48 49 39 39 35V22Z',
  'M25 22V34C18 36 15 40 15 46V80C15 85 18 88 23 88H41C46 88 49 85 49 80V46C49 40 46 36 39 34V22Z',
  'M25 22V34L8 76C5 83 9 88 16 88H48C55 88 59 83 56 76L39 34V22Z',
  'M25 22V34H18C11 34 7 38 7 44V54L14 61L7 68V78C7 84 11 88 17 88H47C53 88 57 84 57 78V68L50 61L57 54V44C57 38 53 34 46 34H39V22Z',
];
let n = 0;
export function bottle(hex, shape = 0, cork = true) {
  const id = 'b' + (++n), [L, C, h] = hexToLch(hex), lo = lchToHex([L * 0.55, C * 0.95, h]), hi = lchToHex([Math.min(0.96, L + 0.14), C * 0.8, h]), B = BODY[shape];
  return `<svg class="bottle" viewBox="0 0 64 94" aria-hidden="true"><defs>
<linearGradient id="${id}l" x1="0" y1="0" x2=".25" y2="1"><stop offset="0" stop-color="${hi}"/><stop offset=".45" stop-color="${hex}"/><stop offset="1" stop-color="${lo}"/></linearGradient>
<linearGradient id="${id}g" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#fff" stop-opacity=".55"/><stop offset=".3" stop-color="#cfe0ff" stop-opacity=".12"/><stop offset=".8" stop-color="#cfe0ff" stop-opacity=".08"/><stop offset="1" stop-color="#fff" stop-opacity=".38"/></linearGradient>
<linearGradient id="${id}c" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#e2b983"/><stop offset=".5" stop-color="#c08d55"/><stop offset="1" stop-color="#80552b"/></linearGradient>
<radialGradient id="${id}s" cx=".5" cy=".95" r=".6"><stop offset="0" stop-color="${hi}" stop-opacity=".95"/><stop offset="1" stop-color="${hi}" stop-opacity="0"/></radialGradient>
<clipPath id="${id}p"><path d="${B}"/></clipPath></defs>
<path d="${B}" fill="#1b2452" fill-opacity=".55"/>
<g clip-path="url(#${id}p)"><path d="M0 47Q16 43.500 32 47T64 47V94H0Z" fill="url(#${id}l)"/><path d="M0 47Q16 43.500 32 47T64 47V49.500Q48 53 32 49.500T0 49.500Z" fill="#fff" fill-opacity=".38"/><rect y="50" width="64" height="44" fill="url(#${id}s)"/><circle cx="24" cy="66" r="1.800" fill="#fff" fill-opacity=".7"/><circle cx="38" cy="59" r="1.200" fill="#fff" fill-opacity=".6"/><circle cx="42" cy="74" r="1.500" fill="#fff" fill-opacity=".5"/></g>
<path d="${B}" fill="url(#${id}g)" stroke="#eaf1ff" stroke-opacity=".75" stroke-width="1.500"/>
<path d="M15 55C16 47 20 42 26 39" fill="none" stroke="#fff" stroke-opacity=".85" stroke-width="3" stroke-linecap="round"/>
<g class="cork" ${cork ? '' : 'opacity="0"'}><path d="M25 5H39L38 20H26Z" fill="url(#${id}c)"/><ellipse cx="32" cy="5" rx="7" ry="2.200" fill="#efcf9f"/></g>
<rect x="22" y="17" width="20" height="6.500" rx="3.200" fill="#dbe7ff" fill-opacity=".5" stroke="#fff" stroke-opacity=".8"/>
<path d="M23.500 26H40.500" stroke="#f4cf7c" stroke-width="2.600" stroke-linecap="round"/></svg>`;
}
