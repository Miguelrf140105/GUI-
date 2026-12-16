import { bindPlan, BuildingPlan, validPlan } from './mapa.model';

describe('Identidad y geometría del mapa', () => {
  const plan = (): BuildingPlan => ({
    version: 1,
    siteCode: 'SC',
    floors: Array.from({ length: 8 }, (_, i) => ({
      number: i + 1,
      locationCode: `SC-P0${i + 1}`,
      slabs: [],
      voids: [],
      rooms: [
        {
          key: 'a',
          label: 'Aula',
          kind: 'classroom',
          locationCode: `SC-P0${i + 1}-A`,
          x: 0,
          z: 0,
          width: 3,
          depth: 3,
          furniture: [],
        },
      ],
    })),
  });
  it('resuelve exclusivamente el código autorizado y conserva su identidad real', () => {
    const floors = bindPlan(plan(), [
      { id: 987, code: 'sc-p01-a', name: 'Nombre vigente', stateId: 1 },
      { id: 123, code: 'OTRA-SEDE', name: 'Aula', stateId: 1 },
    ]);
    expect(floors.length).toBe(1);
    expect(floors[0].rooms[0].location?.id).toBe(987);
  });
  it('no enlaza por nombre ni recupera ambientes borrados o de otro alcance', () => {
    expect(
      bindPlan(plan(), [
        { id: 2, code: 'SC-P01-A', stateId: 2 },
        { id: 3, code: 'OTRA', name: 'Aula' },
      ])
    ).toEqual([]);
  });
  it('rechaza datos incompletos y tamaños que no se pueden representar', () => {
    expect(validPlan(plan())).toBeTrue();
    expect(validPlan(null)).toBeFalse();
    const broken: any = plan();
    broken.floors[0] = null;
    expect(validPlan(broken)).toBeFalse();
    const dimensions = plan();
    dimensions.floors[0].rooms[0].width = Infinity;
    expect(validPlan(dimensions)).toBeFalse();
  });
});
