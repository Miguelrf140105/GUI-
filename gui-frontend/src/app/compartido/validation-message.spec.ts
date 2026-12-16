import { validationMessage } from './validation-message';
describe('Motivos de validación', () => {
  it('explica campo obligatorio y correo sin mostrar sus valores', () => {
    expect(validationMessage({required:true}, 'Nombre completo')).toBe('Nombre completo: es obligatorio.');
    expect(validationMessage({email:true}, 'Correo')).toBe('Correo: introduce un correo válido.');
  });
  it('explica límites y no presenta errores para un campo válido', () => {
    expect(validationMessage({min:{min:1,actual:0}}, 'Cantidad')).toContain('mínimo es 1');
    expect(validationMessage({maxlength:{requiredLength:80}}, 'Nombre')).toContain('máximo 80');
    expect(validationMessage(null)).toBe('');
  });
});
