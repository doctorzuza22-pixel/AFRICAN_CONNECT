import React from 'react';
import { View, Text } from 'react-native';
import Svg, { Circle, Path, Ellipse, Rect, Line } from 'react-native-svg';

export default function AfricanStickerArt({label,emoji,size=54}:{label:string;emoji:string;size?:number}){
 const key=label.toLowerCase();
 const color=key.includes('bridge')?'#E7A33E':key.includes('tree')||key.includes('baobab')?'#4E9A68':key.includes('drum')?'#B96B43':key.includes('taxi')?'#E8C84A':key.includes('mountain')||key.includes('falls')?'#4F9DB5':'#C98A45';
 return <View style={{width:size,height:size,alignItems:'center',justifyContent:'center'}}>
  <Svg width={size} height={size} viewBox="0 0 64 64">
   <Circle cx="32" cy="32" r="28" fill={color} opacity=".16"/>
   <Circle cx="32" cy="32" r="25" fill="none" stroke={color} strokeWidth="2.5"/>
   {key.includes('bridge')?<><Path d="M9 43 Q32 12 55 43" fill="none" stroke={color} strokeWidth="4"/><Path d="M9 43 H55 M16 38 V48 M25 31 V48 M39 31 V48 M48 38 V48" stroke={color} strokeWidth="2.5"/></>:
   key.includes('tree')||key.includes('baobab')||key.includes('morula')?<><Path d="M29 46 L29 27 L23 20 M35 46 L35 27 L42 20" stroke="#80552F" strokeWidth="5" strokeLinecap="round"/><Path d="M17 26 Q10 13 23 14 Q28 5 34 14 Q47 8 48 22 Q57 30 43 33 H19 Q8 32 17 26Z" fill="#4E9A68" stroke="#2F7448" strokeWidth="2"/></>:
   key.includes('drum')?<><Path d="M20 18 Q32 9 44 18 L41 45 Q32 53 23 45Z" fill="#B96B43" stroke="#75452E" strokeWidth="2"/><Ellipse cx="32" cy="18" rx="12" ry="5" fill="#F2D7A3" stroke="#75452E" strokeWidth="2"/><Path d="M23 27 L41 38 M41 27 L23 38" stroke="#F2D7A3" strokeWidth="2"/></>:
   key.includes('rondavel')||key.includes('kgotla')?<><Path d="M13 31 L32 14 L51 31Z" fill="#B96B43" stroke="#75452E" strokeWidth="2"/><Rect x="17" y="31" width="30" height="17" rx="2" fill="#D6A46D" stroke="#75452E" strokeWidth="2"/><Path d="M28 48 V36 Q32 31 36 36 V48" fill="#75452E"/></>:
   key.includes('taxi')?<><Rect x="12" y="26" width="40" height="17" rx="5" fill="#E8C84A" stroke="#765A20" strokeWidth="2"/><Path d="M20 26 L25 18 H41 L47 26" fill="#9BD0DC" stroke="#765A20" strokeWidth="2"/><Circle cx="22" cy="44" r="5" fill="#333"/><Circle cx="43" cy="44" r="5" fill="#333"/></>:
   key.includes('vuvuzela')?<><Path d="M15 39 L47 18 L53 25 L20 46Z" fill="#D64B36" stroke="#8F3027" strokeWidth="2"/><Path d="M43 19 L51 12 M47 25 L58 22 M38 17 L42 7" stroke={color} strokeWidth="2.5"/></>:
   key.includes('cloth')||key.includes('shweshwe')||key.includes('headwrap')?<><Path d="M15 17 H49 V47 H15Z" fill="#315F9B" stroke="#203D6C" strokeWidth="2"/><Path d="M15 25 H49 M15 35 H49 M25 17 V47 M38 17 V47" stroke="#F4E5C9" strokeWidth="2" strokeDasharray="3 3"/></>:
   <><Circle cx="32" cy="28" r="13" fill={color} opacity=".8"/><Path d="M18 44 Q32 34 46 44" fill="none" stroke={color} strokeWidth="4" strokeLinecap="round"/><Circle cx="27" cy="27" r="2" fill="#fff"/><Circle cx="37" cy="27" r="2" fill="#fff"/><Path d="M27 34 Q32 39 37 34" fill="none" stroke="#fff" strokeWidth="2" strokeLinecap="round"/></>}
  </Svg>
  <Text style={{position:'absolute',fontSize:22}}>{emoji}</Text>
 </View>;
}
