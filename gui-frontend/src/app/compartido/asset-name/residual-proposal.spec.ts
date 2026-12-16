import { residualProposal } from './residual-proposal';

describe('Propuesta de residual sin multiplicación decimal binaria', () => {
  it('redondea medios céntimos y admite coma decimal', () => {
    expect(residualProposal('1,15', '10')).toBe('0.12');
    expect(residualProposal('1.05', '10')).toBe('0.11');
    expect(residualProposal('1000', '10')).toBe('100.00');
  });
  it('respeta los límites monetarios y distingue vacíos de cero', () => {
    expect(residualProposal('999999999999.99', '100')).toBe('999999999999.99');
    expect(residualProposal('0', '100')).toBe('0.00');
    expect(residualProposal('', '10')).toBe('');
    expect(residualProposal('100', '100.01')).toBe('');
    expect(residualProposal('1000000000000', '10')).toBe('');
  });
});
