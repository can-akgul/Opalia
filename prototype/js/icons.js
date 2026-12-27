const s = (d, extra = '') => `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" ${extra}>${d}</svg>`;
export const I = {
  flame: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 2c1 4 6 6 6 12a6 6 0 0 1-12 0c0-3 2-4 2-7 2 1 3 2 3 4 1-2 2-5 1-9Z" fill="#ffb734"/><path d="M12 12c1 2 3 3 3 5a3 3 0 0 1-6 0c0-2 2-3 3-5Z" fill="#fff1b3"/></svg>',
  cal: s('<rect x="3.500" y="5" width="17" height="15.500" rx="4"/><path d="M8 3v4M16 3v4M3.500 10.500h17"/><circle cx="12" cy="15.500" r="1.800" fill="currentColor"/>'),
  planet: s('<circle cx="12" cy="12" r="5.500"/><path d="M6.800 10C3.500 12 1.700 14.200 2.300 15.300c1 1.700 6.100.7 11.400-2.300S22.500 6.400 21.700 4.800c-.6-1-3-.8-6 .3"/>'),
  helmet: s('<circle cx="12" cy="11.500" r="8.500"/><rect x="6.500" y="7.500" width="11" height="8" rx="4"/><path d="M8 21h8"/>'),
  drop: s('<path d="M12 3s6.500 7 6.500 11.500a6.500 6.500 0 0 1-13 0C5.500 10 12 3 12 3Z"/><path d="M9 15a3 3 0 0 0 3 3"/>'),
  note: s('<path d="M5 4h14v11l-5 5H5Z"/><path d="M8.500 9h7M8.500 13h4M14 20v-5h5"/>'),
  music: s('<path d="M9 18V5.500l10-2V16"/><circle cx="6.500" cy="18" r="2.500"/><circle cx="16.500" cy="16" r="2.500"/>'),
  photo: s('<rect x="3" y="5" width="18" height="14.500" rx="4"/><circle cx="8.500" cy="10" r="1.600"/><path d="m4 17 5-4 3.500 2.500L16 12l5 4"/>'),
  undo: s('<path d="M8 5 4 9l4 4"/><path d="M4 9h9.500a5.500 5.500 0 0 1 0 11H9"/>'),
  x: s('<path d="M6 6l12 12M18 6 6 18"/>'),
  l: s('<path d="m14.500 5-7 7 7 7"/>'), r: s('<path d="m9.500 5 7 7-7 7"/>'),
  lock: s('<rect x="5" y="11" width="14" height="9.500" rx="3"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>'),
  shake: s('<path d="M12 4v4M12 16v4M4 12h4M16 12h4"/><circle cx="12" cy="12" r="2.500"/>'),
  stars: s('<path d="m4 17 5-9 6 5 5-8"/><circle cx="4" cy="17" r="1.500" fill="currentColor"/><circle cx="9" cy="8" r="1.500" fill="currentColor"/><circle cx="15" cy="13" r="1.500" fill="currentColor"/><circle cx="20" cy="5" r="1.500" fill="currentColor"/>'),
  duo: '<svg viewBox="0 0 34 22" aria-hidden="true"><circle cx="12" cy="11" r="8.500" fill="#ff7fc0"/><circle cx="22" cy="11" r="8.500" fill="#4fd8f2" fill-opacity=".85"/><path d="M7 7a6 6 0 0 1 4-2.500M18 7a6 6 0 0 1 4-2.500" stroke="#fff" stroke-width="2" stroke-linecap="round" fill="none"/></svg>',
  astro: '<svg viewBox="0 0 90 90" aria-hidden="true"><defs><linearGradient id="av" x1="0" y1="0" x2="1" y2="1"><stop stop-color="#7fd4ff"/><stop offset=".5" stop-color="#3f51c9"/><stop offset="1" stop-color="#20184f"/></linearGradient><linearGradient id="aw" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#fff"/><stop offset="1" stop-color="#aeb9e6"/></linearGradient></defs><path d="M22 74c0-10 10-14 23-14s23 4 23 14v7H22Z" fill="url(#aw)"/><circle cx="45" cy="40" r="28" fill="url(#aw)"/><rect x="24" y="25" width="42" height="31" rx="15" fill="url(#av)" stroke="#f3bd55" stroke-width="3"/><path d="M31 37c1-4 4-6 8-6" stroke="#fff" stroke-width="3.500" stroke-linecap="round" fill="none"/><path d="M12 53c-7 5-10 9-8 11 4 5 27-1 50-13s38-25 35-30c-2-3-7-2-14 0" fill="none" stroke="#ffd36b" stroke-width="3.500" stroke-linecap="round"/></svg>',
};
