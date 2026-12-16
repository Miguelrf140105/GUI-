import { ValidationErrors } from '@angular/forms';

export function validationMessage(errors: ValidationErrors | null, label = 'Este campo'): string {
  if (!errors) return '';
  if (errors.required) return `${label}: es obligatorio.`;
  if (errors.email) return `${label}: introduce un correo válido.`;
  if (errors.minlength) return label.toLowerCase().includes('contraseña')
    ? `La contraseña debe tener al menos ${errors.minlength.requiredLength} caracteres.`
    : `${label}: mínimo ${errors.minlength.requiredLength} caracteres.`;
  if (errors.maxlength) return `${label}: máximo ${errors.maxlength.requiredLength} caracteres.`;
  if (errors.min) return `${label}: el valor mínimo es ${errors.min.min}.`;
  if (errors.max) return `${label}: el valor máximo es ${errors.max.max}.`;
  if (errors.pattern) return `${label}: el formato no es válido.`;
  return `${label}: revisa el valor introducido.`;
}
