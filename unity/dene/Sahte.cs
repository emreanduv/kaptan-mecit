using System;
namespace UnityEngine {
public static class Mathf { public const float PI=(float)Math.PI, Rad2Deg=57.29578f, Deg2Rad=0.0174533f;
 public static float Clamp(float v,float a,float b)=>v<a?a:v>b?b:v; public static int Clamp(int v,int a,int b)=>v<a?a:v>b?b:v; public static float Clamp01(float v)=>Clamp(v,0,1);
 public static float Abs(float v)=>Math.Abs(v); public static float Sign(float v)=>v>=0?1:-1; public static float Max(float a,float b)=>Math.Max(a,b); public static float Min(float a,float b)=>Math.Min(a,b);
 public static float Lerp(float a,float b,float t)=>a+(b-a)*Clamp01(t); public static float Sin(float v)=>(float)Math.Sin(v); public static float Cos(float v)=>(float)Math.Cos(v); public static float Exp(float v)=>(float)Math.Exp(v); public static float Sqrt(float v)=>(float)Math.Sqrt(v); public static float Atan2(float y,float x)=>(float)Math.Atan2(y,x);}
public struct Vector2 { public float x,y; public Vector2(float a,float b){x=a;y=b;}
 public static Vector2 zero=>new Vector2(0,0); public static Vector2 up=>new Vector2(0,1);
 public float sqrMagnitude=>x*x+y*y; public float magnitude=>(float)Math.Sqrt(sqrMagnitude); public Vector2 normalized{get{var m=magnitude; return m>1e-5f?this/m:zero;}}
 public static Vector2 operator+(Vector2 a,Vector2 b)=>new Vector2(a.x+b.x,a.y+b.y); public static Vector2 operator-(Vector2 a,Vector2 b)=>new Vector2(a.x-b.x,a.y-b.y); public static Vector2 operator-(Vector2 a)=>new Vector2(-a.x,-a.y);
 public static Vector2 operator*(Vector2 a,float d)=>new Vector2(a.x*d,a.y*d); public static Vector2 operator*(float d,Vector2 a)=>new Vector2(a.x*d,a.y*d); public static Vector2 operator/(Vector2 a,float d)=>new Vector2(a.x/d,a.y/d);
 public static bool operator==(Vector2 a,Vector2 b)=>(a-b).sqrMagnitude<1e-10; public static bool operator!=(Vector2 a,Vector2 b)=>!(a==b); public override bool Equals(object o)=>o is Vector2 v&&v==this; public override int GetHashCode()=>0;
 public static float Dot(Vector2 a,Vector2 b)=>a.x*b.x+a.y*b.y; public static Vector2 Lerp(Vector2 a,Vector2 b,float t){t=Mathf.Clamp01(t);return a+(b-a)*t;}
 public static Vector2 MoveTowards(Vector2 c,Vector2 t,float m){var d=t-c;var l=d.magnitude;return l<=m||l==0?t:c+d/l*m;}
 public static Vector2 ClampMagnitude(Vector2 v,float m)=>v.sqrMagnitude>m*m?v.normalized*m:v;
 public static float Angle(Vector2 a,Vector2 b){var d=Mathf.Clamp(Dot(a.normalized,b.normalized),-1,1);return (float)Math.Acos(d)*Mathf.Rad2Deg;}
 public static implicit operator Vector3(Vector2 v)=>new Vector3(v.x,v.y,0); }
public struct Vector3 { public float x,y,z; public Vector3(float a,float b,float c){x=a;y=b;z=c;}
 public static Vector3 zero=>new Vector3(0,0,0); public float sqrMagnitude=>x*x+y*y+z*z; public float magnitude=>(float)Math.Sqrt(sqrMagnitude); public Vector3 normalized{get{var m=magnitude;return m>1e-5f?this/m:zero;}}
 public static Vector3 operator+(Vector3 a,Vector3 b)=>new Vector3(a.x+b.x,a.y+b.y,a.z+b.z); public static Vector3 operator-(Vector3 a,Vector3 b)=>new Vector3(a.x-b.x,a.y-b.y,a.z-b.z);
 public static Vector3 operator*(Vector3 a,float d)=>new Vector3(a.x*d,a.y*d,a.z*d); public static Vector3 operator/(Vector3 a,float d)=>new Vector3(a.x/d,a.y/d,a.z/d);
 public static Vector3 Lerp(Vector3 a,Vector3 b,float t){t=Mathf.Clamp01(t);return a+(b-a)*t;}
 public static Vector3 RotateTowards(Vector3 c,Vector3 t,float r,float m)=>t; public static implicit operator Vector2(Vector3 v)=>new Vector2(v.x,v.y); }
}
