import React, { useEffect, useMemo, useState } from 'react';
import { SafeAreaProvider, SafeAreaView } from 'react-native-safe-area-context';
import { ArrowLeft, Bell, Building2, CheckCheck, ChevronRight, Compass, HeartPulse, Info, MessageCircle, Mic, EllipsisVertical, Phone, Plus, Search, Send, ShoppingBag, Store, UserRound, Users, Video, Wrench, Globe2, MapPin, Briefcase } from 'lucide-react-native';
import {
  BackHandler, Image, KeyboardAvoidingView, Platform, ScrollView,
  StatusBar, StyleSheet, Text, TextInput, Pressable, View
} from 'react-native';

type Tab = 'Chats' | 'Calls' | 'Communities' | 'Discover' | 'Profile';
type Screen = 'main' | 'chat' | 'business' | 'marketplace' | 'health' | 'services';
type Message = { id: number; text: string; mine: boolean; time: string; sender?: string; voice?: boolean };
type Chat = { id: number; name: string; initials: string; preview: string; time: string; unread: number; online?: boolean; avatarUri?: string; sent?: boolean; voice?: boolean; group?: boolean; messages: Message[] };

const TEAL = '#087F78';
const TEAL_DARK = '#075E57';
const INK = '#172321';
const MUTED = '#788582';
const LINE = '#E7EEEC';
const PALE = '#E8F5F2';

const initialChats: Chat[] = [
  { id: 1, name: 'Amahle M.', initials: 'AM', avatarUri: 'https://images.unsplash.com/photo-1531123897727-8f129e1688ce?auto=format&fit=crop&crop=faces&w=160&h=160&q=85', preview: 'Sharp, I will send it now', time: '09:41', unread: 2, online: true, messages: [
    { id: 1, text: 'Hey! How are things going?', mine: false, time: '09:38' },
    { id: 2, text: 'All good this side. And you?', mine: true, time: '09:39' },
    { id: 3, text: 'Sharp, I will send it now', mine: false, time: '09:41' }
  ]},
  { id: 2, name: 'African Connect Team', initials: 'AC', preview: 'Naledi: Welcome to the community space', time: 'Yesterday', unread: 0, group: true, messages: [
    { id: 1, text: 'Welcome to the community space', mine: false, sender: 'Naledi', time: 'Yesterday' }
  ]},
  { id: 3, name: 'Thabo', initials: 'T', avatarUri: 'https://images.unsplash.com/photo-1506277886164-e25aa3f4ef7f?auto=format&fit=crop&crop=faces&w=160&h=160&q=85', preview: 'Thanks, I will send the details shortly.', time: 'Yesterday', unread: 0, online: true, sent: true, messages: [
    { id: 1, text: 'Did the supplier confirm the delivery date?', mine: false, time: 'Yesterday' },
    { id: 2, text: 'Thanks, I will send the details shortly.', mine: true, time: 'Yesterday' }
  ]},
  { id: 4, name: 'Bloemhof Hustlers', initials: 'BH', preview: 'Sipho: New local business joined the group', time: 'Tue', unread: 5, group: true, messages: [
    { id: 1, text: 'New local business joined the group', mine: false, sender: 'Sipho', time: '11:05' }
  ]},
  { id: 5, name: 'Lerato', initials: 'L', avatarUri: 'https://images.unsplash.com/photo-1529139574466-a303027c1d8b?auto=format&fit=crop&crop=faces&w=160&h=160&q=85', preview: '0:42', time: 'Tue', unread: 0, voice: true, messages: [
    { id: 1, text: 'Voice message', mine: false, voice: true, time: '13:42' }
  ]},
  { id: 6, name: 'Soweto Food & Makers', initials: 'SM', preview: 'Kabelo: Saturday vendor list is ready', time: 'Tue', unread: 1, group: true, messages: [
    { id: 1, text: 'Saturday vendor list is ready', mine: false, sender: 'Kabelo', time: '10:18' }
  ]}
];

const categories = [
  { icon: Building2, title: 'Businesses', detail: 'Find local shops and hustles', screen: 'business' as Screen },
  { icon: ShoppingBag, title: 'Marketplace', detail: 'Shop from African sellers', screen: 'marketplace' as Screen },
  { icon: HeartPulse, title: 'Health', detail: 'Care, doctors and wellness', screen: 'health' as Screen },
  { icon: Wrench, title: 'Services', detail: 'Find help in your area', screen: 'services' as Screen }
];

function Avatar({ label, online, size = 52, uri }: { label: string; online?: boolean; size?: number; uri?: string }) {
  return <View style={[styles.avatar, { width: size, height: size, borderRadius: size / 2, overflow: 'visible' }]}>
    {uri ? <Image source={{ uri }} style={{ width: size, height: size, borderRadius: size / 2 }} /> : <Text style={[styles.avatarText, { fontSize: size * 0.32 }]}>{label}</Text>}
    {online ? <View style={styles.onlineDot} /> : null}
  </View>;
}
function TopBrand() {
  return <View style={styles.topBrand}>
    <View style={styles.brandMark}><Text style={styles.brandMarkText}>AC</Text></View>
    <Text style={styles.brandName}>AFRICAN <Text style={{ color: TEAL }}>CONNECT</Text></Text>
  </View>;
}
function Pill({ children }: { children: React.ReactNode }) {
  return <View style={styles.pill}><Text style={styles.pillText}>{children}</Text></View>;
}

function AppContent() {
  const [tab, setTab] = useState<Tab>('Chats');
  const [screen, setScreen] = useState<Screen>('main');
  const [selectedChatId, setSelectedChatId] = useState<number | null>(null);
  const [chats, setChats] = useState<Chat[]>(initialChats);
  const [search, setSearch] = useState('');
  const [messageDraft, setMessageDraft] = useState('');
  const [businessSearch, setBusinessSearch] = useState('');
  const [country, setCountry] = useState('South Africa');
  const [notice, setNotice] = useState('');

  const selectedChat = chats.find(c => c.id === selectedChatId) ?? null;
  const goBack = () => {
    if (screen === 'chat') {
      setScreen('main'); setSelectedChatId(null); setMessageDraft(''); return true;
    }
    if (screen !== 'main') { setScreen('main'); return true; }
    if (tab !== 'Chats') { setTab('Chats'); return true; }
    return false;
  };

  useEffect(() => {
    const sub = BackHandler.addEventListener('hardwareBackPress', goBack);
    return () => sub.remove();
  }, [screen, tab, selectedChatId]);

  const openChat = (id: number) => {
    setSelectedChatId(id); setScreen('chat');
    setChats(old => old.map(c => c.id === id ? { ...c, unread: 0 } : c));
  };
  const sendMessage = () => {
    const value = messageDraft.trim();
    if (!value || !selectedChatId) return;
    const time = new Date().toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' });
    setChats(old => old.map(c => c.id === selectedChatId
      ? { ...c, preview: value, time, sent: true, voice: false, messages: [...c.messages, { id: Date.now(), text: value, mine: true, time }] }
      : c));
    setMessageDraft('');
  };

  const filteredChats = useMemo(() => chats.filter(c => c.name.toLowerCase().includes(search.toLowerCase())), [chats, search]);
  const filteredBusinesses = useMemo(() => [
    { name: 'Ubuntu Market', type: 'Food & Groceries', place: 'South Africa', size: 'Micro business' },
    { name: 'Accra Style House', type: 'Clothing & Fashion', place: 'Ghana', size: 'Small business' },
    { name: 'Harare Auto Hub', type: 'Automotive', place: 'Zimbabwe', size: 'Medium business' },
    { name: 'Zuza Fashion Corner', type: 'Clothing & Fashion', place: 'South Africa', size: 'Individual seller' }
  ].filter(b => (b.name + b.type + b.place).toLowerCase().includes(businessSearch.toLowerCase()))
   .sort((a, b) => Number(b.place === country) - Number(a.place === country)), [businessSearch, country]);

  const goTab = (next: Tab) => { setTab(next); setScreen('main'); setSelectedChatId(null); setSearch(''); setNotice(''); };

  const renderChat = () => selectedChat ? <KeyboardAvoidingView style={styles.flex} behavior={Platform.OS === 'ios' ? 'padding' : undefined}>
    <View style={styles.chatHeader}>
      <Pressable onPress={goBack} style={styles.backButton} accessibilityLabel="Back to chats"><ArrowLeft size={22} color={TEAL_DARK} strokeWidth={2} /></Pressable>
      <Avatar label={selectedChat.initials} online={selectedChat.online} size={40} uri={selectedChat.avatarUri} />
      <View style={styles.chatHeaderInfo}><Text style={styles.chatName}>{selectedChat.name}</Text><Text style={styles.chatStatus}>{selectedChat.online ? 'online' : 'tap here for contact info'}</Text></View>
      <Pressable style={styles.headerAction} accessibilityLabel="Voice call" onPress={() => setNotice('Voice calling will be connected in a future release.')}><Phone size={19} color={TEAL_DARK} /></Pressable>
      <Pressable style={styles.headerAction} accessibilityLabel="Video call" onPress={() => setNotice('Video calling will be connected in a future release.')}><Video size={19} color={TEAL_DARK} /></Pressable>
      <Pressable style={styles.headerAction} accessibilityLabel="More chat options" onPress={() => setNotice('Chat options will be available with account sync.')}><EllipsisVertical size={19} color={TEAL_DARK} /></Pressable>
    </View>
    <ScrollView style={styles.messagesArea} contentContainerStyle={styles.messagesContent}>
      <View style={styles.previewNote}><Info size={15} color={TEAL_DARK} /><Text style={styles.encryptionText}>Messages you add here stay on this device in this preview.</Text></View>
      {selectedChat.messages.map(m => <View key={m.id} style={[styles.messageBubble, m.mine ? styles.myMessage : styles.theirMessage]}>
        {!m.mine && selectedChat.group && m.sender ? <Text style={styles.messageSender}>{m.sender}</Text> : null}
        {m.voice ? <View style={styles.voiceMessage}><Mic size={17} color={TEAL_DARK} /><Text style={styles.messageText}>Voice message</Text><Text style={styles.voiceDuration}>0:42</Text></View> : <Text style={styles.messageText}>{m.text}</Text>}
        <View style={styles.messageMeta}><Text style={styles.messageTime}>{m.time}</Text>{m.mine ? <CheckCheck size={14} color={TEAL_DARK} /> : null}</View>
      </View>)}
    </ScrollView>
    {notice ? <Text style={styles.notice}>{notice}</Text> : null}
    <View style={styles.composer}>
      <TextInput value={messageDraft} onChangeText={setMessageDraft} placeholder="Message" placeholderTextColor={MUTED} style={styles.composerInput} multiline />
      <Pressable onPress={sendMessage} style={styles.sendButton} accessibilityLabel="Send message"><Send size={19} color="#FFFFFF" strokeWidth={2.2} /></Pressable>
    </View>
  </KeyboardAvoidingView> : null;

  const renderDirectoryScreen = () => {
    const title = screen === 'business' ? 'Businesses' : screen === 'marketplace' ? 'Marketplace' : screen === 'health' ? 'Health & wellness' : 'Services';
    return <View style={styles.flex}>
      <View style={styles.subHeader}><Pressable onPress={goBack} style={styles.backButton}><Text style={styles.backArrow}>‹</Text></Pressable><Text style={styles.subHeaderTitle}>{title}</Text></View>
      <ScrollView contentContainerStyle={styles.pageContent}>
        {screen === 'business' ? <>
          <Text style={styles.pageHeading}>Discover local businesses</Text><Text style={styles.pageSub}>Support neighbourhood hustles and established African companies.</Text>
          <TextInput value={businessSearch} onChangeText={setBusinessSearch} placeholder="Search businesses or categories" placeholderTextColor={MUTED} style={styles.searchInput} />
          <View style={styles.countryPicker}>{['South Africa', 'Ghana', 'Zimbabwe'].map(c => <Pressable key={c} onPress={() => setCountry(c)} style={[styles.countryChip, country === c && styles.countryChipActive]}><Text style={[styles.countryChipText, country === c && styles.countryChipTextActive]}>{c}</Text></Pressable>)}</View>
          {filteredBusinesses.map(b => <View key={b.name} style={styles.listingCard}><View style={styles.listingIcon}><Store size={24} color={TEAL_DARK} /></View><View style={styles.flex}><Text style={styles.listingName}>{b.name}</Text><Text style={styles.listingDetail}>{b.type} · {b.place}</Text><Text style={styles.listingSize}>{b.size} · LISTED, NOT VERIFIED</Text></View><ChevronRight size={19} color="#9BA9A5" /></View>)}
          <Pill>Demo directory · No live seller accounts yet</Pill>
        </> : <>
          <Text style={styles.pageHeading}>{screen === 'marketplace' ? 'Shop across Africa' : screen === 'health' ? 'Care closer to home' : 'Find trusted local help'}</Text>
          <Text style={styles.pageSub}>This section is being prepared. We'll connect real providers and secure services before launch.</Text>
          <View style={styles.featureCard}>{(() => { const FeatureIcon = screen === 'marketplace' ? ShoppingBag : screen === 'health' ? HeartPulse : Wrench; return <FeatureIcon size={42} color={TEAL_DARK} strokeWidth={1.8} />; })()}<Text style={styles.cardTitle}>Coming soon</Text><Text style={styles.cardBody}>No real orders, bookings, payments or medical services are available in this preview.</Text></View>
        </>}
      </ScrollView>
    </View>;
  };

  const renderMain = () => {
    if (tab === 'Chats') return <ScrollView contentContainerStyle={styles.pageContent}>
      <View style={styles.homeHeadingRow}><View><Text style={styles.pageHeading}>Chats</Text><Text style={styles.pageSub}>Stay close to your people</Text></View><Pressable style={styles.roundAction} accessibilityLabel="Start a new chat" onPress={() => setNotice('New chats will be available when accounts and contacts are connected.')}><Plus size={24} color={TEAL} strokeWidth={2} /></Pressable></View>
      <View style={styles.searchWrap}><Search size={18} color={MUTED} /><TextInput value={search} onChangeText={setSearch} placeholder="Search or start a new chat" placeholderTextColor={MUTED} style={styles.searchInput} /></View>
      <View style={styles.sectionRow}><Text style={styles.sectionHeading}>RECENT CHATS</Text><Text style={styles.sectionHint}>{chats.length}</Text></View>
      {filteredChats.map(c => <Pressable key={c.id} onPress={() => openChat(c.id)} style={styles.chatRow}>
        <Avatar label={c.initials} online={c.online} uri={c.avatarUri} />
        <View style={styles.chatRowMain}><View style={styles.chatRowTop}><Text numberOfLines={1} style={[styles.chatName, styles.chatRowName]}>{c.name}</Text><Text numberOfLines={1} style={[styles.chatTime, c.unread > 0 && styles.unreadTime]}>{c.time}</Text></View><View style={styles.chatRowBottom}>{c.sent ? <CheckCheck size={15} color={TEAL} /> : null}{c.voice ? <Mic size={15} color={TEAL_DARK} /> : null}<Text numberOfLines={1} style={styles.chatPreview}>{c.preview}</Text>{c.unread > 0 ? <View style={styles.unreadBadge}><Text style={styles.unreadText}>{c.unread}</Text></View> : null}</View></View>
      </Pressable>)}
    </ScrollView>;

    if (tab === 'Calls') return <ScrollView contentContainerStyle={styles.pageContent}>
      <Text style={styles.pageHeading}>Calls</Text><Text style={styles.pageSub}>Connect with people across Africa.</Text>
      <View style={styles.featureCard}><Phone size={42} color={TEAL_DARK} strokeWidth={1.8} /><Text style={styles.cardTitle}>Your calls will appear here</Text><Text style={styles.cardBody}>Voice and video calling need a secure calling service. That integration is not connected in this preview.</Text></View>
    </ScrollView>;

    if (tab === 'Communities') return <ScrollView contentContainerStyle={styles.pageContent}>
      <Text style={styles.pageHeading}>Communities</Text><Text style={styles.pageSub}>Find your people, share ideas and grow together.</Text>
      {[
        { Icon: Globe2, name: 'African Connect Community', detail: 'A place for everyone across Africa' },
        { Icon: MapPin, name: 'Bloemhof Community', detail: 'Local news, events and opportunities' },
        { Icon: Briefcase, name: 'African Entrepreneurs', detail: 'Business owners and independent sellers' }
      ].map(g => <Pressable key={g.name} onPress={() => setNotice('Community group chat will be enabled when real accounts and moderation are ready.')} style={styles.communityCard}><View style={styles.communityIcon}><g.Icon size={23} color={TEAL_DARK} /></View><View style={styles.flex}><Text style={styles.listingName}>{g.name}</Text><Text style={styles.listingDetail}>{g.detail}</Text></View><Text style={styles.chevron}>›</Text></Pressable>)}
      {notice ? <Text style={styles.notice}>{notice}</Text> : null}
    </ScrollView>;

    if (tab === 'Discover') return <ScrollView contentContainerStyle={styles.pageContent}>
      <Text style={styles.pageHeading}>Discover Africa</Text><Text style={styles.pageSub}>Explore services, businesses and opportunities.</Text>
      <View style={styles.discoverBanner}><Text style={styles.bannerEyebrow}>ONE AFRICA. ONE CONNECTION.</Text><Text style={styles.bannerTitle}>Find what you need, close to home.</Text><Text style={styles.bannerBody}>Start with local businesses, then explore more of the continent.</Text></View>
      {categories.map(item => <Pressable key={item.title} onPress={() => { setScreen(item.screen); setBusinessSearch(''); }} style={styles.discoverRow}><View style={styles.discoverIcon}><item.icon size={23} color={TEAL_DARK} /></View><View style={styles.flex}><Text style={styles.listingName}>{item.title}</Text><Text style={styles.listingDetail}>{item.detail}</Text></View><Text style={styles.chevron}>›</Text></Pressable>)}
    </ScrollView>;

    return <ScrollView contentContainerStyle={styles.pageContent}>
      <Text style={styles.pageHeading}>Your profile</Text><Text style={styles.pageSub}>Your African Connect account and preferences.</Text>
      <View style={styles.profileCard}><Avatar label="AC" size={66} /><Text style={styles.cardTitle}>Welcome to African Connect</Text><Text style={styles.cardBody}>Your profile will be connected when secure sign-in is ready.</Text></View>
      <Text style={styles.sectionHeading}>COUNTRY</Text>
      <View style={styles.countryPicker}>{['South Africa', 'Ghana', 'Zimbabwe'].map(c => <Pressable key={c} onPress={() => setCountry(c)} style={[styles.countryChip, country === c && styles.countryChipActive]}><Text style={[styles.countryChipText, country === c && styles.countryChipTextActive]}>{c}</Text></Pressable>)}</View>
      <View style={styles.settingsRow}><Text style={styles.settingsTitle}>Privacy & safety</Text><Text style={styles.chevron}>›</Text></View>
      <View style={styles.settingsRow}><Text style={styles.settingsTitle}>Help & support</Text><Text style={styles.chevron}>›</Text></View>
      <Pill>EARLY ACCESS · DEMO ACCOUNT</Pill>
    </ScrollView>;
  };

  return <SafeAreaView style={styles.safe} edges={['top','bottom','left','right']}>
    <StatusBar barStyle="dark-content" backgroundColor="#FFFFFF" translucent={false} />
    {screen === 'chat' ? renderChat() : screen !== 'main' ? renderDirectoryScreen() : <>
      <View style={styles.appHeader}><TopBrand /><Pressable style={styles.headerAction} accessibilityLabel="Notifications" onPress={() => setNotice('Notifications will appear here when accounts are connected.')}><Bell size={19} color={TEAL_DARK} /></Pressable></View>
      <View style={styles.flex}>{renderMain()}</View>
      {notice && tab !== 'Communities' ? <Pressable onPress={() => setNotice('')} style={styles.noticeBar}><Text style={styles.notice}>{notice}  ×</Text></Pressable> : null}
      <View style={styles.bottomNav}>
        {([
          { name: 'Chats', Icon: MessageCircle }, { name: 'Calls', Icon: Phone }, { name: 'Communities', Icon: Users }, { name: 'Discover', Icon: Compass }, { name: 'Profile', Icon: UserRound }
        ] as const).map(({ name, Icon }) => <Pressable key={name} onPress={() => goTab(name)} style={styles.navItem} accessibilityRole="button" accessibilityLabel={name}>
          <Icon size={20} color={tab === name ? TEAL : '#98A5A1'} strokeWidth={tab === name ? 2.3 : 1.8} />
          <Text style={[styles.navLabel, tab === name && styles.navLabelActive]}>{name}</Text>
        </Pressable>)}
      </View>
    </>}
  </SafeAreaView>;
}

export default function App() {
  return <SafeAreaProvider><AppContent /></SafeAreaProvider>;
}

const styles = StyleSheet.create({
  safe: { flex: 1, backgroundColor: '#FFFFFF' },
  flex: { flex: 1 },
  appHeader: { height: 58, paddingHorizontal: 18, flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', borderBottomWidth: 1, borderBottomColor: LINE, backgroundColor: '#FFFFFF' },
  topBrand: { flexDirection: 'row', alignItems: 'center', gap: 9 },
  brandMark: { width: 32, height: 32, borderRadius: 10, backgroundColor: TEAL, alignItems: 'center', justifyContent: 'center' },
  brandMarkText: { color: '#FFFFFF', fontSize: 12, fontWeight: '900', letterSpacing: -1 },
  brandName: { color: INK, fontSize: 13, fontWeight: '900', letterSpacing: 0.8 },
  headerAction: { width: 38, height: 38, borderRadius: 19, backgroundColor: PALE, alignItems: 'center', justifyContent: 'center', marginLeft: 5 },
  headerActionText: { color: TEAL_DARK, fontSize: 20, fontWeight: '700' },
  pageContent: { paddingHorizontal: 18, paddingTop: 22, paddingBottom: 30 },
  homeHeadingRow: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' },
  pageHeading: { color: INK, fontSize: 28, fontWeight: '800', letterSpacing: -0.7 },
  pageSub: { color: MUTED, fontSize: 13, marginTop: 5, lineHeight: 19, marginBottom: 18 },
  roundAction: { width: 42, height: 42, borderRadius: 21, backgroundColor: PALE, alignItems: 'center', justifyContent: 'center' },
  roundActionText: { color: TEAL, fontSize: 26, lineHeight: 29 },
  searchWrap: { height: 46, flexDirection: 'row', alignItems: 'center', gap: 10, backgroundColor: '#F3F7F6', borderRadius: 13, paddingHorizontal: 14, marginBottom: 19, borderWidth: 1, borderColor: '#EDF2F0' },
  searchInput: { flex: 1, height: 46, paddingHorizontal: 0, color: INK, fontSize: 14 },
  sectionRow: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', marginBottom: 6 },
  sectionHeading: { color: MUTED, fontSize: 10, fontWeight: '800', letterSpacing: 1.4, marginTop: 10, marginBottom: 8 },
  sectionHint: { color: MUTED, fontSize: 11 },
  chatRow: { flexDirection: 'row', alignItems: 'center', paddingVertical: 13, borderBottomWidth: 1, borderBottomColor: '#F0F3F2', gap: 12 },
  avatar: { backgroundColor: '#DDF1ED', alignItems: 'center', justifyContent: 'center', position: 'relative' },
  avatarText: { color: TEAL_DARK, fontWeight: '800' },
  onlineDot: { position: 'absolute', width: 12, height: 12, borderRadius: 6, right: 0, bottom: 1, backgroundColor: '#20B56B', borderWidth: 2, borderColor: '#FFFFFF' },
  chatRowMain: { flex: 1, minWidth: 0 },
  chatRowTop: { flexDirection: 'row', alignItems: 'center', width: '100%' },
  chatName: { color: INK, fontSize: 15, fontWeight: '700' },
  chatRowName: { flex: 1, minWidth: 0, marginRight: 8 },
  chatTime: { color: MUTED, fontSize: 10, width: 82, minWidth: 82, textAlign: 'right', flexShrink: 0 },
  unreadTime: { color: TEAL, fontWeight: '800' },
  chatRowBottom: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', marginTop: 5 },
  chatPreview: { color: MUTED, fontSize: 12, flex: 1, marginRight: 8 },
  unreadBadge: { minWidth: 19, height: 19, borderRadius: 10, backgroundColor: TEAL, alignItems: 'center', justifyContent: 'center', paddingHorizontal: 5 },
  unreadText: { color: '#FFFFFF', fontSize: 10, fontWeight: '800' },
  bottomNav: { minHeight: 68, borderTopWidth: 1, borderTopColor: LINE, flexDirection: 'row', alignItems: 'center', justifyContent: 'space-around', backgroundColor: '#FFFFFF', paddingHorizontal: 4, paddingTop: 7, paddingBottom: 9 },
  navItem: { flex: 1, minWidth: 0, alignItems: 'center', justifyContent: 'center', gap: 3, paddingHorizontal: 1 },
  navLabel: { color: '#98A5A1', fontSize: 8, fontWeight: '600', textAlign: 'center' },
  navLabelActive: { color: TEAL, fontWeight: '800' },
  chatHeader: { height: 62, flexDirection: 'row', alignItems: 'center', paddingHorizontal: 9, borderBottomWidth: 1, borderBottomColor: LINE, gap: 8 },
  backButton: { width: 36, height: 42, alignItems: 'center', justifyContent: 'center' },
  backArrow: { color: TEAL_DARK, fontSize: 36, lineHeight: 40 },
  chatHeaderInfo: { flex: 1, marginLeft: 2 },
  chatStatus: { color: MUTED, fontSize: 10, marginTop: 3 },
  messagesArea: { flex: 1, backgroundColor: '#F4F8F6' },
  messagesContent: { padding: 14, paddingBottom: 24 },
  previewNote: { flexDirection: 'row', alignItems: 'center', gap: 7, backgroundColor: PALE, borderRadius: 10, padding: 10, alignSelf: 'center', maxWidth: '94%', marginBottom: 18 },
  encryptionText: { flex: 1, color: TEAL_DARK, fontSize: 10, lineHeight: 15, textAlign: 'center' },
  messageSender: { color: TEAL_DARK, fontSize: 11, fontWeight: '800', marginBottom: 4 },
  messageMeta: { flexDirection: 'row', alignItems: 'center', justifyContent: 'flex-end', gap: 4, marginTop: 4 },
  voiceMessage: { flexDirection: 'row', alignItems: 'center', gap: 8 },
  voiceDuration: { color: INK, fontSize: 12, fontWeight: '700' },
  messageBubble: { maxWidth: '82%', borderRadius: 13, paddingHorizontal: 12, paddingTop: 9, paddingBottom: 6, marginBottom: 9 },
  myMessage: { backgroundColor: '#DDF4E8', alignSelf: 'flex-end', borderTopRightRadius: 3 },
  theirMessage: { backgroundColor: '#FFFFFF', alignSelf: 'flex-start', borderTopLeftRadius: 3 },
  messageText: { color: INK, fontSize: 14, lineHeight: 20 },
  messageTime: { color: '#87938F', fontSize: 9, textAlign: 'right' },
  composer: { flexDirection: 'row', alignItems: 'flex-end', padding: 9, gap: 8, backgroundColor: '#F8FAF9', borderTopWidth: 1, borderTopColor: LINE },
  composerInput: { flex: 1, minHeight: 42, maxHeight: 100, borderRadius: 22, backgroundColor: '#FFFFFF', paddingHorizontal: 16, paddingTop: 11, paddingBottom: 10, color: INK, borderWidth: 1, borderColor: LINE, fontSize: 14 },
  sendButton: { width: 42, height: 42, borderRadius: 21, backgroundColor: TEAL, alignItems: 'center', justifyContent: 'center' },
  sendButtonText: { color: '#FFFFFF', fontSize: 19, fontWeight: '800' },
  subHeader: { height: 58, flexDirection: 'row', alignItems: 'center', borderBottomWidth: 1, borderBottomColor: LINE, paddingHorizontal: 9 },
  subHeaderTitle: { color: INK, fontSize: 17, fontWeight: '800', marginLeft: 5 },
  countryPicker: { flexDirection: 'row', flexWrap: 'wrap', gap: 7, marginBottom: 16 },
  countryChip: { borderWidth: 1, borderColor: LINE, borderRadius: 18, paddingHorizontal: 11, paddingVertical: 8 },
  countryChipActive: { backgroundColor: TEAL, borderColor: TEAL },
  countryChipText: { color: MUTED, fontSize: 11 },
  countryChipTextActive: { color: '#FFFFFF', fontWeight: '700' },
  listingCard: { flexDirection: 'row', alignItems: 'center', gap: 12, padding: 13, borderWidth: 1, borderColor: LINE, borderRadius: 14, marginBottom: 10, backgroundColor: '#FFFFFF' },
  listingIcon: { width: 48, height: 48, borderRadius: 13, backgroundColor: PALE, alignItems: 'center', justifyContent: 'center' },
  listingName: { color: INK, fontSize: 14, fontWeight: '800' },
  listingDetail: { color: MUTED, fontSize: 11, marginTop: 4 },
  listingSize: { color: TEAL, fontSize: 9, marginTop: 6, fontWeight: '700' },
  chevron: { color: '#9BA9A5', fontSize: 25 },
  pill: { alignSelf: 'flex-start', backgroundColor: PALE, overflow: 'hidden', borderRadius: 16, paddingHorizontal: 10, paddingVertical: 7, marginTop: 12 },
  pillText: { color: TEAL_DARK, fontSize: 10, fontWeight: '700' },
  featureCard: { backgroundColor: PALE, borderRadius: 18, padding: 22, alignItems: 'center', marginTop: 10 },
  featureEmoji: { fontSize: 42, marginBottom: 12 },
  cardTitle: { color: INK, fontSize: 17, fontWeight: '800', textAlign: 'center' },
  cardBody: { color: MUTED, fontSize: 12, textAlign: 'center', lineHeight: 19, marginTop: 8 },
  communityCard: { flexDirection: 'row', alignItems: 'center', gap: 12, padding: 15, borderRadius: 14, borderWidth: 1, borderColor: LINE, marginBottom: 10 },
  communityIcon: { width: 42, height: 42, borderRadius: 13, backgroundColor: PALE, alignItems: 'center', justifyContent: 'center' },
  discoverBanner: { backgroundColor: TEAL_DARK, borderRadius: 18, padding: 20, marginBottom: 17 },
  bannerEyebrow: { color: '#B9E6DC', fontSize: 9, letterSpacing: 1.5, fontWeight: '800' },
  bannerTitle: { color: '#FFFFFF', fontSize: 22, fontWeight: '800', marginTop: 10, lineHeight: 28 },
  bannerBody: { color: '#D5EEE8', fontSize: 12, marginTop: 8, lineHeight: 18 },
  discoverRow: { flexDirection: 'row', alignItems: 'center', padding: 13, borderWidth: 1, borderColor: LINE, borderRadius: 14, marginBottom: 10, gap: 12 },
  discoverIcon: { width: 48, height: 48, borderRadius: 14, backgroundColor: PALE, alignItems: 'center', justifyContent: 'center' },
  profileCard: { backgroundColor: '#F4F8F6', borderRadius: 17, padding: 22, alignItems: 'center', marginBottom: 20 },
  settingsRow: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', paddingVertical: 16, borderBottomWidth: 1, borderBottomColor: LINE },
  settingsTitle: { color: INK, fontSize: 14, fontWeight: '600' },
  notice: { color: TEAL_DARK, fontSize: 11, padding: 10, lineHeight: 16 },
  noticeBar: { backgroundColor: PALE, borderTopWidth: 1, borderTopColor: LINE }
});
