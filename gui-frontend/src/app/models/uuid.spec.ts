import { createUuid } from './uuid';

describe('UUID en HTTP de red local', () => {
  it('genera UUID v4 distintos sin randomUUID nativo', () => {
    const fake = { getRandomValues: (bytes: Uint8Array): Uint8Array => {
      for (let i = 0; i < bytes.length; i++) bytes[i] = (i * 17 + sequence) & 255;
      sequence++;
      return bytes;
    }};
    let sequence = 0;
    spyOnProperty(globalThis, 'crypto', 'get').and.returnValue(fake as Crypto);
    const first = createUuid();
    expect(first).toMatch(/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/);
    expect(createUuid()).not.toBe(first);
  });
  it('conserva la implementacion nativa cuando existe', () => {
    const native = jasmine.createSpy().and.returnValue('native-uuid');
    spyOnProperty(globalThis, 'crypto', 'get').and.returnValue({ randomUUID: native } as unknown as Crypto);
    expect(createUuid()).toBe('native-uuid');
    expect(native).toHaveBeenCalled();
  });
});
