import { Row } from '../../../models/shared.model';

/** Geometry has stable location codes, never database identities or inventory data. */
export interface PlanRect {
  x: number;
  z: number;
  width: number;
  depth: number;
}
export interface PlanFurniture extends PlanRect {
  kind: 'table' | 'bench' | 'chair' | 'pingpong';
  angle: number;
}
export interface PlanRoom extends PlanRect {
  doorSide?: 'north' | 'south';
  key: string;
  locationCode: string | null;
  label: string;
  kind: 'bathroom' | 'stairs' | 'elevator' | 'passage' | 'lab' | 'classroom' | 'office';
  furniture: PlanFurniture[];
}
export interface PlanFloor {
  number: number;
  locationCode: string;
  rooms: PlanRoom[];
  slabs: PlanRect[];
  voids: PlanRect[];
}
export interface BuildingPlan {
  version: number;
  siteCode: string;
  floors: PlanFloor[];
}
export interface BoundRoom extends PlanRoom {
  location?: Row;
}
export interface BoundFloor extends Omit<PlanFloor, 'rooms'> {
  rooms: BoundRoom[];
}

/** Exact canonical codes resolve the session's live rows; IDs are never guessed by name. */
export function bindPlan(plan: BuildingPlan, locations: Row[]): BoundFloor[] {
  const byCode = new Map(
    locations
      .filter((r) => Number(r.stateId) !== 2 && Number.isSafeInteger(r.id) && r.id > 0)
      .map((r) => [String(r.code).toUpperCase(), r])
  );
  return plan.floors
    .map((f) => ({
      ...f,
      rooms: f.rooms.map((r) => ({
        ...r,
        location: r.locationCode ? byCode.get(r.locationCode.toUpperCase()) : undefined,
      })),
    }))
    .filter((f) => f.rooms.some((r) => !!r.location) || byCode.has(f.locationCode));
}

/** Guards malformed geometry before any GPU resources are allocated. */
export function validPlan(value: any): value is BuildingPlan {
  return (
    !!value &&
    value.version === 1 &&
    value.siteCode === 'SC' &&
    Array.isArray(value.floors) &&
    value.floors.length === 8 &&
    value.floors.every((f: any) => !!f) &&
    new Set(value.floors.map((f: any) => f.number)).size === 8 &&
    value.floors.every(
      (f: any) =>
        Number.isInteger(f.number) &&
        f.number >= 1 &&
        f.number <= 8 &&
        typeof f.locationCode === 'string' &&
        Array.isArray(f.rooms) &&
        f.rooms.length < 250 &&
        Array.isArray(f.slabs) &&
        Array.isArray(f.voids) &&
        f.slabs.length < 250 &&
        f.voids.length < 250 &&
        [...f.rooms, ...f.slabs, ...f.voids].every(
          (r: any) =>
            !!r &&
            [r.x, r.z, r.width, r.depth].every(Number.isFinite) &&
            Math.abs(r.x) < 100 &&
            Math.abs(r.z) < 100 &&
            r.width > 0 &&
            r.width < 100 &&
            r.depth > 0 &&
            r.depth < 100
        ) &&
        f.rooms.every(
          (r: any) =>
            typeof r.key === 'string' &&
            typeof r.label === 'string' &&
            (r.locationCode === null || typeof r.locationCode === 'string') &&
            Array.isArray(r.furniture) &&
            r.furniture.length < 1000 &&
            r.furniture.every(
              (i: any) =>
                !!i &&
                [i.x, i.z, i.width, i.depth, i.angle].every(Number.isFinite) &&
                i.width > 0 &&
                i.width < 100 &&
                i.depth > 0 &&
                i.depth < 100
            )
        )
    )
  );
}
