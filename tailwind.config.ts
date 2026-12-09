import type { Config } from 'tailwindcss';
export default { content: ['./app/**/*.{ts,tsx}', './components/**/*.{ts,tsx}'], theme: { extend: { colors: { navy:'#0A192F', royal:'#1D4ED8', gold:'#F59E0B', amber:'#FDE047' }, fontFamily: { sans:['Arial','sans-serif'] } } }, plugins: [] } satisfies Config;
