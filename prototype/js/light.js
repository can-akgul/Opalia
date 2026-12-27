// Küre ve şişelerin ortak stüdyo ışığı. Tüm cam yüzeyler aynı sahneyi yansıtır.
export const ENV = `
vec3 env(vec3 d){
  d=normalize(d);
  vec3 c = mix(vec3(.022,.026,.036), vec3(.23,.255,.31), smoothstep(-.4,1.,d.y));
  c += vec3(.42,.26,.12)*smoothstep(-.25,-1.,d.y)*.55;               // raftan dönen sıcak ışık
  vec3 k=normalize(vec3(-.52,.60,.61)), r=normalize(cross(vec3(0.,1.,0.),k)), u=cross(k,r);
  float w=dot(d,k);
  if(w>0.){ vec2 q=vec2(dot(d,r),dot(d,u))/w; vec2 b=abs(q-vec2(0.,.02))-vec2(.30,.40);  // büyük yumuşak pencere
    float s=1.-smoothstep(-.03,.07,length(max(b,0.))+min(max(b.x,b.y),0.));
    c += vec3(1.,.985,.95)*s*(1.35+1.15*smoothstep(-.4,.45,q.y)); }
  vec3 k2=normalize(vec3(.90,.10,.30)), r2=normalize(cross(vec3(0.,1.,0.),k2)); float w2=dot(d,k2);
  if(w2>0.){ vec2 q=vec2(dot(d,r2),d.y)/w2; c += vec3(.80,.88,1.)*(1.-smoothstep(.07,.17,abs(q.x)))*(1.-smoothstep(.45,.85,abs(q.y)))*1.25; }
  // Küçük yan lambalar: tek pencere yerine zengin yansıma
  c += vec3(1.,.84,.66)*pow(max(dot(d,normalize(vec3(-.80,-.40,.35))),0.),18.)*.55;
  c += vec3(.86,.94,1.)*pow(max(dot(d,normalize(vec3(.42,.80,.42))),0.),160.)*1.5;
  return c;
}`;
