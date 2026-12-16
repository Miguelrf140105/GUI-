import {
  AfterViewInit,
  Component,
  ElementRef,
  EventEmitter,
  Input,
  NgZone,
  OnChanges,
  OnDestroy,
  Output,
  ViewChild,
} from '@angular/core';
import * as THREE from 'three';
import { OrbitControls } from 'three/examples/jsm/controls/OrbitControls';
import { Row } from '../../../models/shared.model';
import { BoundFloor, BoundRoom, PlanFurniture, PlanRect } from './mapa.model';

/** GPU rendering only. Authorization, API requests and business rules live outside this component. */
@Component({
  selector: 'gui-building-scene',
  template:
    '<div #surface class="scene-surface" role="img" aria-label="Maqueta 3D de ubicaciones. Utiliza también los selectores de piso y ambiente."></div>',
  styles: [
    ':host{display:block;min-width:0;height:100%}.scene-surface{width:100%;height:100%;min-height:360px;overflow:hidden}',
  ],
})
export class BuildingSceneComponent implements AfterViewInit, OnChanges, OnDestroy {
  @ViewChild('surface', { static: true }) surface!: ElementRef<HTMLDivElement>;
  @Input() floors: BoundFloor[] = [];
  @Input() floorNumber: number | null = null;
  @Input() roomKey: string | null = null;
  @Input() assets: Row[] = [];
  @Input() focusRoom = false;
  @Output() floorPicked = new EventEmitter<number>();
  @Output() roomPicked = new EventEmitter<string>();
  @Output() assetPicked = new EventEmitter<number>();
  @Output() unavailable = new EventEmitter<string>();
  private renderer?: THREE.WebGLRenderer;
  private camera = new THREE.OrthographicCamera(-30, 30, 30, -30, 0.1, 300);
  private scene = new THREE.Scene();
  private content = new THREE.Group();
  private controls?: OrbitControls;
  private resize?: ResizeObserver;
  private materials = new Map<string, THREE.MeshStandardMaterial>();
  private cube = new THREE.BoxGeometry(1, 1, 1);
  private ball = new THREE.SphereGeometry(0.2, 12, 8);
  private textures: THREE.Texture[] = [];
  private spriteMaterials: THREE.SpriteMaterial[] = [];
  private raycaster = new THREE.Raycaster();
  private down = { x: 0, y: 0 };
  private disposed = false;
  private frame: number | null = null;
  private viewSize = { width: 40, height: 40, center: new THREE.Vector3() };

  constructor(private zone: NgZone) {}
  ngAfterViewInit(): void {
    this.zone.runOutsideAngular(() => {
      try {
        this.renderer = new THREE.WebGLRenderer({
          antialias: true,
          alpha: true,
          powerPreference: 'low-power',
        });
        this.renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 1.5));
        this.renderer.outputEncoding = THREE.sRGBEncoding;
        this.renderer.toneMapping = THREE.ACESFilmicToneMapping;
        this.renderer.toneMappingExposure = 0.85;
        this.renderer.setClearColor(0xf4f6f2, 1);
        this.surface.nativeElement.appendChild(this.renderer.domElement);
        this.scene.add(new THREE.HemisphereLight(0xffffff, 0x9aab91, 0.65));
        const light = new THREE.DirectionalLight(0xffffff, 0.8);
        light.position.set(-20, 50, 25);
        this.scene.add(light);
        this.scene.add(this.content);
        this.controls = new OrbitControls(this.camera, this.renderer.domElement);
        this.controls.enableDamping = false;
        this.controls.minPolarAngle = 0.2;
        this.controls.maxPolarAngle = Math.PI / 2.2;
        this.controls.minZoom = 0.6;
        this.controls.maxZoom = 4;
        this.controls.addEventListener('change', this.schedule);
        this.renderer.domElement.addEventListener('pointerdown', this.pointerDown);
        this.renderer.domElement.addEventListener('pointerup', this.pointerUp);
        this.renderer.domElement.addEventListener('webglcontextlost', this.contextLost);
        this.resize = new ResizeObserver(() => this.resizeView());
        this.resize.observe(this.surface.nativeElement);
        this.rebuild();
      } catch {
        // Defer the fallback until the parent has completed its initial view check.
        queueMicrotask(() => {
          if (!this.disposed)
            this.zone.run(() =>
              this.unavailable.emit(
                'El visor 3D no está disponible en este dispositivo. Puedes consultar los ambientes con los selectores.'
              )
            );
        });
      }
    });
  }
  ngOnChanges(): void {
    if (this.renderer) this.zone.runOutsideAngular(() => this.rebuild());
  }

  private material(name: string): THREE.MeshStandardMaterial {
    const colors: Record<string, number> = {
      floor: 0xe7e3d8,
      corridor: 0xc5d1bd,
      wall: 0xc0c7b7,
      wood: 0xbda27c,
      seat: 0x628b70,
      metal: 0x65746c,
      glass: 0x99bac0,
      board: 0x315e49,
      white: 0xf4f4eb,
      dark: 0x3b4b44,
      selected: 0xb6d9bb,
      muted: 0xc1c6bd,
      pin: 0x18704c,
    };
    let material = this.materials.get(name);
    if (!material) {
      material = new THREE.MeshStandardMaterial({
        color: colors[name] || colors.wall,
        roughness: 0.8,
        metalness: name === 'metal' ? 0.25 : 0,
      });
      this.materials.set(name, material);
    }
    return material;
  }
  private box(
    parent: THREE.Object3D,
    w: number,
    h: number,
    d: number,
    x: number,
    y: number,
    z: number,
    mat: string
  ): THREE.Mesh {
    const mesh = new THREE.Mesh(this.cube, this.material(mat));
    mesh.scale.set(Math.max(0.02, w), Math.max(0.02, h), Math.max(0.02, d));
    mesh.position.set(x, y, z);
    parent.add(mesh);
    return mesh;
  }
  private clearContent(): void {
    this.content.clear();
    this.textures.forEach((t) => t.dispose());
    this.textures = [];
    this.spriteMaterials.forEach((m) => m.dispose());
    this.spriteMaterials = [];
  }
  private rebuild(): void {
    if (this.disposed || !this.renderer || !this.controls) return;
    this.clearContent();
    const overview = this.floorNumber === null;
    const visible = overview
      ? this.floors
      : this.floors.filter((f) => f.number === this.floorNumber);
    for (const floor of visible) {
      const level = overview ? (floor.number - 1) * 3.15 : 0;
      const group = new THREE.Group();
      group.position.y = level;
      group.userData = { floorNumber: floor.number };
      this.content.add(group);
      for (const slab of floor.slabs)
        for (const part of this.cutVoids(slab, floor.voids))
          this.box(group, part.width, 0.24, part.depth, part.x, -0.15, part.z, 'corridor');
      for (const room of floor.rooms) {
        if (room.kind === 'passage') continue;
        const parent = new THREE.Group();
        parent.position.set(room.x, 0, room.z);
        parent.userData = {
          floorNumber: floor.number,
          roomKey: room.key,
          enabled: !!room.location,
        };
        group.add(parent);
        const selected = room.key === this.roomKey && !overview;
        this.box(
          parent,
          room.width,
          0.13,
          room.depth,
          0,
          0,
          0,
          selected ? 'selected' : room.location ? 'floor' : 'muted'
        );
        this.walls(parent, room, overview ? 2.5 : 0.85);
        // Overview shows the building's volume; furniture is rendered only on an exposed floor.
        if (!overview || floor.number === Math.max(...visible.map((f) => f.number)))
          this.furnish(parent, room);
        if (overview) {
          this.box(parent, room.width * 0.6, 0.65, 0.045, 0, 1.6, -room.depth / 2 - 0.025, 'glass');
        } else if (room.location) {
          const label = /^\d+$/.test(room.key)
            ? room.key
            : room.kind === 'stairs'
            ? room.label
            : room.kind === 'bathroom'
            ? String(room.location.name).replace('SS.HH. ', '')
            : String(room.location.name);
          this.label(parent, label, 0, 1.28, room.depth * 0.34, Math.min(room.width * 0.9, 4));
        }
        if (selected && room.location) this.markAssets(parent, room);
      }
    }
    const bounds = new THREE.Box3().setFromObject(this.content);
    if (bounds.isEmpty()) {
      this.schedule();
      return;
    }
    const room = this.floors
      .find((f) => f.number === this.floorNumber)
      ?.rooms.find((r) => r.key === this.roomKey);
    if (!overview && this.focusRoom && room)
      bounds.set(
        new THREE.Vector3(room.x - room.width * 0.65, 0, room.z - room.depth * 0.65),
        new THREE.Vector3(room.x + room.width * 0.65, 3, room.z + room.depth * 0.65)
      );
    const size = bounds.getSize(new THREE.Vector3()),
      center = bounds.getCenter(new THREE.Vector3());
    this.camera.up.set(0, overview ? 1 : 0, overview ? 0 : -1);
    this.controls.minPolarAngle = overview ? 0.2 : 0;
    this.controls.maxPolarAngle = overview ? Math.PI / 2.2 : Math.PI;
    this.controls.enableRotate = overview;
    this.controls.target.copy(center);
    if (overview) {
      this.camera.position
        .copy(center)
        .add(new THREE.Vector3(size.x * 0.95, Math.max(size.x, size.z) * 1.05, size.z * 1.25));
      this.viewSize = {
        width: Math.max(size.x, size.z) * 1.65,
        height: Math.max(size.x, size.z) * 1.28 + size.y * 0.5,
        center,
      };
    } else {
      this.camera.position.set(center.x, 85, center.z + 0.001);
      this.viewSize = { width: size.x + 3, height: size.z + 3, center };
    }
    this.camera.zoom = 1;
    this.camera.lookAt(center);
    this.controls.update();
    this.resizeView();
  }
  private cutVoids(rect: PlanRect, holes: PlanRect[]): PlanRect[] {
    let pieces = [rect];
    for (const hole of holes)
      pieces = pieces.flatMap((r) => {
        const a = r.x - r.width / 2,
          b = r.z - r.depth / 2,
          c = r.x + r.width / 2,
          d = r.z + r.depth / 2;
        const x = Math.max(a, hole.x - hole.width / 2),
          z = Math.max(b, hole.z - hole.depth / 2),
          u = Math.min(c, hole.x + hole.width / 2),
          v = Math.min(d, hole.z + hole.depth / 2);
        if (x >= u || z >= v) return [r];
        return [
          [a, b, c, z],
          [a, v, c, d],
          [a, z, x, v],
          [u, z, c, v],
        ]
          .filter((p) => p[2] - p[0] > 0.001 && p[3] - p[1] > 0.001)
          .map((p) => ({
            x: (p[0] + p[2]) / 2,
            z: (p[1] + p[3]) / 2,
            width: p[2] - p[0],
            depth: p[3] - p[1],
          }));
      });
    return pieces;
  }
  private walls(group: THREE.Group, room: BoundRoom, height: number): void {
    const w = room.width,
      d = room.depth;
    for (const [horizontal, x, z, length] of [
      [true, 0, -d / 2, w],
      [true, 0, d / 2, w],
      [false, -w / 2, 0, d],
      [false, w / 2, 0, d],
    ] as [boolean, number, number, number][]) {
      const door = room.doorSide
        ? horizontal && (room.doorSide === 'north' ? z < 0 : z > 0)
        : horizontal
        ? z < 0
        : room.x < 0
        ? x > 0
        : x < 0;
      if (door && length > 1.5) {
        const part = (length - 0.9) / 2;
        for (const s of [-1, 1])
          this.box(
            group,
            horizontal ? part : 0.13,
            height,
            horizontal ? 0.13 : part,
            x + (horizontal ? (s * (part + 0.9)) / 2 : 0),
            height / 2,
            z + (horizontal ? 0 : (s * (part + 0.9)) / 2),
            'wall'
          );
      } else
        this.box(
          group,
          horizontal ? length : 0.13,
          height,
          horizontal ? 0.13 : length,
          x,
          height / 2,
          z,
          'wall'
        );
    }
  }
  private furnish(group: THREE.Group, room: BoundRoom): void {
    if (room.kind === 'stairs') {
      for (let i = 0; i < 10; i++)
        this.box(
          group,
          room.width * 0.7,
          0.08 + i * 0.055,
          room.depth * 0.075,
          0,
          0.08 + i * 0.0275,
          -room.depth * 0.35 + i * room.depth * 0.075,
          'metal'
        );
      return;
    }
    if (room.kind === 'elevator') {
      this.box(group, room.width * 0.7, 0.1, room.depth * 0.7, 0, 0.09, 0, 'metal');
      return;
    }
    if (room.kind === 'bathroom') {
      this.box(group, 0.5, 0.45, 0.6, -room.width * 0.22, 0.28, room.depth * 0.12, 'white');
      this.box(group, 0.5, 0.15, 0.2, -room.width * 0.22, 0.58, room.depth * 0.12 - 0.24, 'white');
      this.box(group, 0.65, 0.15, 0.4, room.width * 0.23, 0.7, -room.depth * 0.18, 'white');
      return;
    }
    for (const item of room.furniture) this.furniture(group, item);
  }
  private furniture(parent: THREE.Group, item: PlanFurniture): void {
    const group = new THREE.Group();
    group.position.set(item.x, 0, item.z);
    group.rotation.y = item.angle;
    parent.add(group);
    const w = item.width,
      d = item.depth;
    if (item.kind === 'chair') {
      this.box(group, 0.36, 0.08, 0.36, 0, 0.45, 0, 'seat');
      this.box(group, 0.36, 0.33, 0.06, 0, 0.65, 0.16, 'seat');
      this.box(group, 0.09, 0.4, 0.09, 0, 0.2, 0, 'metal');
      return;
    }
    this.box(
      group,
      w,
      0.12,
      d,
      0,
      item.kind === 'bench' ? 0.9 : 0.76,
      0,
      item.kind === 'bench' ? 'metal' : item.kind === 'pingpong' ? 'board' : 'wood'
    );
    for (const s of [-1, 1])
      this.box(group, Math.max(0.05, w * 0.08), 0.7, d * 0.65, s * w * 0.34, 0.35, 0, 'metal');
    if (item.kind === 'pingpong') this.box(group, w, 0.15, 0.035, 0, 0.89, 0, 'white');
    if (item.kind === 'bench') {
      const sinkZ = -d * 0.3;
      this.box(group, Math.min(w * 0.6, 0.4), 0.035, 0.35, 0, 0.98, sinkZ, 'white');
      this.box(group, 0.035, 0.25, 0.035, w * 0.3, 1.08, sinkZ - 0.16, 'metal');
      this.box(group, w * 0.3, 0.035, 0.035, w * 0.15, 1.2, sinkZ - 0.16, 'metal');
    }
  }
  private label(
    parent: THREE.Object3D,
    text: string,
    x: number,
    y: number,
    z: number,
    width: number
  ): void {
    const canvas = document.createElement('canvas');
    canvas.width = 512;
    canvas.height = 96;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;
    ctx.fillStyle = 'rgba(250,251,246,.94)';
    ctx.fillRect(0, 0, 512, 96);
    ctx.fillStyle = '#214c37';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.font = '600 36px system-ui';
    ctx.fillText(text, 256, 48, 480);
    const texture = new THREE.CanvasTexture(canvas);
    texture.encoding = THREE.sRGBEncoding;
    this.textures.push(texture);
    const material = new THREE.SpriteMaterial({
      map: texture,
      depthTest: false,
      transparent: true,
    });
    this.spriteMaterials.push(material);
    const sprite = new THREE.Sprite(material);
    sprite.position.set(x, y, z);
    sprite.scale.set(Math.max(1, width), Math.max(0.3, width * 0.1875), 1);
    sprite.renderOrder = 10;
    parent.add(sprite);
  }
  private markAssets(group: THREE.Group, room: BoundRoom): void {
    this.assets.forEach((asset, i) => {
      const pin = new THREE.Group();
      pin.userData = { assetId: asset.id };
      group.add(pin);
      const x = ((i % 3) - 1) * Math.min(0.9, room.width * 0.2),
        z = (Math.floor(i / 3) - 1) * Math.min(0.8, room.depth * 0.15);
      this.box(pin, 0.045, 0.5, 0.045, x, 1.4, z, 'pin');
      const ball = new THREE.Mesh(this.ball, this.material('pin'));
      ball.position.set(x, 1.75, z);
      pin.add(ball);
    });
  }
  private resizeView(): void {
    if (!this.renderer || this.disposed) return;
    const { clientWidth: w, clientHeight: h } = this.surface.nativeElement;
    if (!w || !h) return;
    this.renderer.setSize(w, h, false);
    const aspect = w / h;
    const height = Math.max(this.viewSize.height, this.viewSize.width / aspect) * 1.06;
    this.camera.left = (-height * aspect) / 2;
    this.camera.right = (height * aspect) / 2;
    this.camera.top = height / 2;
    this.camera.bottom = -height / 2;
    this.camera.updateProjectionMatrix();
    this.schedule();
  }
  private schedule = (): void => {
    if (this.disposed || this.frame !== null) return;
    this.frame = requestAnimationFrame(() => {
      this.frame = null;
      this.renderer?.render(this.scene, this.camera);
    });
  };
  private pointerDown = (e: PointerEvent): void => {
    this.down = { x: e.clientX, y: e.clientY };
  };
  private pointerUp = (e: PointerEvent): void => {
    if (!this.renderer || Math.hypot(e.clientX - this.down.x, e.clientY - this.down.y) > 5) return;
    const rect = this.renderer.domElement.getBoundingClientRect();
    this.raycaster.setFromCamera(
      new THREE.Vector2(
        ((e.clientX - rect.left) / rect.width) * 2 - 1,
        (-(e.clientY - rect.top) / rect.height) * 2 + 1
      ),
      this.camera
    );
    const hits = this.raycaster
      .intersectObject(this.content, true)
      .filter((h) => !(h.object instanceof THREE.Sprite));
    if (!hits.length) return;
    let object: THREE.Object3D | null = hits[0].object;
    while (object) {
      const data = object.userData;
      if (data.assetId) {
        this.zone.run(() => this.assetPicked.emit(data.assetId));
        return;
      }
      if (this.floorNumber !== null && data.roomKey) {
        if (data.enabled) this.zone.run(() => this.roomPicked.emit(data.roomKey));
        return;
      }
      if (this.floorNumber === null && data.floorNumber) {
        this.zone.run(() => this.floorPicked.emit(data.floorNumber));
        return;
      }
      object = object.parent;
    }
  };
  private contextLost = (event: Event): void => {
    event.preventDefault();
    this.zone.run(() =>
      this.unavailable.emit(
        'El visor perdió la conexión gráfica. Recarga la vista para volver a abrirlo.'
      )
    );
  };
  ngOnDestroy(): void {
    this.disposed = true;
    if (this.frame !== null) cancelAnimationFrame(this.frame);
    this.resize?.disconnect();
    this.controls?.removeEventListener('change', this.schedule);
    this.controls?.dispose();
    const canvas = this.renderer?.domElement;
    canvas?.removeEventListener('pointerdown', this.pointerDown);
    canvas?.removeEventListener('pointerup', this.pointerUp);
    canvas?.removeEventListener('webglcontextlost', this.contextLost);
    this.clearContent();
    this.materials.forEach((m) => m.dispose());
    this.cube.dispose();
    this.ball.dispose();
    this.renderer?.dispose();
    canvas?.remove();
  }
}
