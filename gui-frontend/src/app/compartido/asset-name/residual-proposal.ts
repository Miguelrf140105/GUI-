/** Propuesta en céntimos enteros. Los cálculos contables definitivos siguen en BigDecimal. */
export function residualProposal(price: unknown, percent: unknown): string {
  const integerCents = (value: unknown): number | null => {
    const match = /^(\d+)(?:[.,](\d{1,2}))?$/.exec(String(value ?? '').trim());
    if (!match) return null;
    const amount = Number(match[1] + (match[2] || '').padEnd(2, '0'));
    return Number.isSafeInteger(amount) && amount >= 0 ? amount : null;
  };
  const cents = integerCents(price),
    basisPoints = integerCents(percent);
  if (cents === null || cents > 99999999999999 || basisPoints === null || basisPoints > 10000)
    return '';
  // Separar cociente y resto evita multiplicar dos enteros cuyo producto exceda 2^53.
  const residual =
    Math.floor(cents / 10000) * basisPoints +
    Math.floor(((cents % 10000) * basisPoints + 5000) / 10000);
  return `${Math.floor(residual / 100)}.${String(residual % 100).padStart(2, '0')}`;
}
