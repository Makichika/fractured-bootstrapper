// Embedded in the lobby closure. The service remains the authority for each field.
var matchRules=(function(groups){
    var active=null, fields={}, storeKey='PrivateSpace.presets.v1';
    groups.forEach(function(g){g.fields.forEach(function(f){fields[f.key]=f;});});
    var localized={
    "F1 access":["F1-Zugriff","Доступ к F1","F1 权限"],
    "Enable F1 for this match":["F1 für dieses Spiel aktivieren","Включить F1 на этот матч","本局启用 F1"],
    "Select at least one player":["Mindestens einen Spieler wählen","Выберите хотя бы одного игрока","请至少选择一名玩家"],
    "Selected players can edit both teams. Profiles stay on their PC.":["Ausgewählte Spieler können beide Teams bearbeiten. Profile bleiben lokal.","Выбранные игроки могут менять обе команды. Профили хранятся на их ПК.","获准玩家可修改双方队伍。预设保存在各自电脑上。"],
    "Team":["Team","Команда","队伍"],
    "Single map":["Eine Karte","Одна карта","单张地图"],
    "Hull cap 10,000,000":["Maximum 10.000.000","Предел 10 000 000","上限 10,000,000"],
    "Applies if that mode wins the vote":["Wenn dieser Modus gewinnt","Если этот режим выиграет голосование","该模式投票获胜后生效"],
    "Upgrade every X levels":["Upgrade alle X Stufen","Улучшение каждые X уровней","每 X 级升级一次"],
    "Hull cap: 10,000,000":["Rumpflimit 10.000.000","Предел прочности 10 000 000","舰体上限 10,000,000"],
    "Name required · max 20 presets":["Name erforderlich · max. 20","Нужно имя · максимум 20","请输入名称 · 最多 20 个"],
    "Map & teams": [
        "Karte und Teams",
        "Карта и команды",
        "地图和队伍"
    ],
    "Game mode": [
        "Spielmodus",
        "Режим игры",
        "游戏模式"
    ],
    "Map variant": [
        "Kartenvariante",
        "Вариант карты",
        "地图变体"
    ],
    "Slots · team 1": [
        "Plätze · Team 1",
        "Мест в команде 1",
        "队伍 1 人数"
    ],
    "Slots · team 2": [
        "Plätze · Team 2",
        "Мест в команде 2",
        "队伍 2 人数"
    ],
    "Ships": [
        "Schiffe",
        "Корабли",
        "舰船"
    ],
    "Copies of the same ship": [
        "Identische Schiffe",
        "Одинаковые корабли",
        "同型舰船数量"
    ],
    "Allowed ships": [
        "Erlaubte Schiffe",
        "Доступные корабли",
        "允许使用的舰船"
    ],
    "Hull points": [
        "Rumpfpunkte",
        "Прочность корпуса",
        "舰体生命值"
    ],
    "Damage coefficient": [
        "Schadensfaktor",
        "Коэффициент урона",
        "伤害系数"
    ],
    "Respawn time": [
        "Wiedereinstiegszeit",
        "Время возрождения",
        "重生时间"
    ],
    "Level progression speed": [
        "Stufenaufstieg",
        "Скорость развития",
        "升级速度"
    ],
    "Friendly fire": [
        "Eigenbeschuss",
        "Огонь по своим",
        "友军伤害"
    ],
    "Lobby vote": [
        "Lobby-Abstimmung",
        "Голосование в лобби",
        "大厅投票"
    ],
    "Presets": [
        "Vorlagen",
        "Наборы правил",
        "预设"
    ],
    "Match settings": [
        "Spieleinstellungen",
        "Настройки матча",
        "比赛设置"
    ],
    "Random": [
        "Zufällig",
        "Случайно",
        "随机"
    ],
    "Settings changed. Reopen this menu.": [
        "Regeln geändert. Menü erneut öffnen.",
        "Правила изменились. Откройте меню заново.",
        "规则已更改，请重新打开菜单。"
    ],
    "Combat bonuses require a Conquest mode.": [
        "Kampfboni erfordern Conquest.",
        "Боевые бонусы требуют режима Conquest.",
        "战斗加成需要征服模式。"
    ],
    "Invalid choice": [
        "Ungültige Auswahl",
        "Недопустимый выбор",
        "无效选项"
    ],
    "Too many participants · team ": [
        "Zu viele Spieler · Team ",
        "Слишком много участников · команда ",
        "人数过多 · 队伍"
    ],
    "Last Stand requires PvE with fill, 5 + 5 slots and no manual or extra AI.": [
        "Last Stand erfordert PvE mit Auffüllen, 5 + 5 Plätzen und ohne zusätzliche oder manuelle KI.",
        "Для Last Stand нужны PvE, автозаполнение, 5 + 5 мест и отсутствие дополнительных или вручную добавленных ботов.",
        "Last Stand 需要 PvE 自动补位、双方各 5 个位置，不能手动或额外添加 AI。"
    ],
    " custom setting(s)": [
        " eigene Regeln",
        " изм. правил",
        " 项自定义设置"
    ],
    "Pending": [
        "In Prüfung",
        "На проверке",
        "待验证"
    ],
    "Unavailable": [
        "Nicht verfügbar",
        "Недоступно",
        "不可用"
    ],
    "Variants in Conquest and FrontLine": [
        "Varianten für Conquest und FrontLine",
        "Варианты для Conquest и FrontLine",
        "征服和前线模式可选变体"
    ],
    "On": [
        "Ein",
        "Вкл.",
        "开启"
    ],
    "Off": [
        "Aus",
        "Выкл.",
        "关闭"
    ],
    "Experimental · ": [
        "Experimentell · ",
        "Эксперимент · ",
        "实验性 · "
    ],
    "Local storage unavailable": [
        "Lokaler Speicher nicht verfügbar",
        "Локальное хранилище недоступно",
        "本地存储不可用"
    ],
    "Save failed": [
        "Speichern fehlgeschlagen",
        "Не удалось сохранить",
        "保存失败"
    ],
    "Presets stay on this device. The server uses the lobby rules at launch.": [
        "Vorlagen bleiben lokal. Beim Start übernimmt der Server die Regeln der Lobby.",
        "Наборы хранятся на устройстве. Сервер применит правила лобби при запуске.",
        "预设保存在本机。比赛开始时服务器将应用大厅规则。"
    ],
    "Preset name": [
        "Name der Vorlage",
        "Название набора",
        "预设名称"
    ],
    "Save": [
        "Speichern",
        "Сохранить",
        "保存"
    ],
    "Enter a unique name": [
        "Eindeutigen Namen eingeben",
        "Введите уникальное имя",
        "请输入唯一名称"
    ],
    "Preset incompatible with this server": [
        "Vorlage mit diesem Server inkompatibel",
        "Набор несовместим с сервером",
        "预设与服务器不兼容"
    ],
    "Delete": [
        "Löschen",
        "Удалить",
        "删除"
    ],
    "Confirm": [
        "Bestätigen",
        "Подтвердить",
        "确认"
    ],
    "Settings not confirmed by the server": [
        "Server hat Regeln nicht bestätigt",
        "Сервер не подтвердил правила",
        "服务器未确认规则"
    ],
    "Sending…": [
        "Senden…",
        "Отправка…",
        "正在发送…"
    ],
    "Host": [
        "Gastgeber",
        "Организатор",
        "房主"
    ],
    "View only": [
        "Nur Ansicht",
        "Только просмотр",
        "仅查看"
    ],
    "Match settings service unavailable.": [
        "Regeldienst nicht verfügbar.",
        "Сервис настроек недоступен.",
        "设置服务不可用。"
    ],
    "3v3 caps each team at three slots.": [
        "3v3 erlaubt drei Plätze pro Team.",
        "В режиме 3 на 3 в каждой команде три места.",
        "3 对 3 模式每队最多 3 人。"
    ],
    "Defaults": [
        "Standard",
        "По умолчанию",
        "默认"
    ],
    "Cancel": [
        "Abbrechen",
        "Отмена",
        "取消"
    ],
    "Apply": [
        "Übernehmen",
        "Применить",
        "应用"
    ],
    "Open": [
        "Öffnen",
        "Открыть",
        "打开"
    ],
    "Back": [
        "Zurück",
        "Назад",
        "返回"
    ],
    "All ships": [
        "Alle Schiffe",
        "Все корабли",
        "全部舰船"
    ],
    "Select more ships": [
        "Mehr Schiffe wählen",
        "Выберите больше кораблей",
        "请选择更多舰船"
    ],
    "Saved": [
        "Gespeichert",
        "Сохранено",
        "已保存"
    ]
};
    function tr(fr,en){
        var lang=window.PSLang(),index=['de','ru','zh'].indexOf(lang);
        return lang==='fr'?fr:(localized[en]&&localized[en][index])||en;
    }
    function label(pair){return typeof pair==='string'?pair:tr(pair[0],pair[1]);}
    function title(){return tr('Règles de la partie','Match settings');}
    function allowed(r,f){return !f.pending && (r.ruleKeys||[]).indexOf(f.key)>=0;}
    function values(r,defaults){
        var out={};
        Object.keys(fields).forEach(function(k){
            if(allowed(r,fields[k]))out[k]=defaults?fields[k].base:r.rules[k];
        });
        return out;
    }
    function choices(f,v){
        if(!f.variants)return f.choices;
        var items={};
        (f.variants[v.mode]||['random']).forEach(function(k){
            var bits=k.split(':'),family=bits.length>1?bits[0]:v.mode;
            if(family==='conquest3v3'&&v.mode==='vote'){
                var room=state.room;
                if(room.fill&&(v.team1!==5||v.team2!==5)&&Math.max(v.team1,v.team2)>3)return;
                if([0,1].some(function(t){return room.bots[t].length+room.people.filter(function(p){return p.team===t;}).length>3;}))return;
            }
            var maps={discovery:'Zarek Ice',arkain:'Titan Eye',rift:'FrontLine Benni',infection:'Push',payload:'Payload',horde:'Final Stand',conquestcharon:'A1 / B2 · Charon',conquestxmas:'A1 / B2 · Xmas'};
            items[k]=k==='random'?(maps[v.mode]||tr('Aléatoire','Random')):(bits.length>1?label(fields.mode.choices[family])+' · ':'')+bits[bits.length-1].replace('_',' / ');
        });
        return items;
    }
    function valid(f,x,v){
        if(f.hulls)return typeof x==='number'&&x%1===0&&x>=0&&x<Math.pow(2,Object.keys(f.hulls).length);
        var items=choices(f,v);
        if(items)return typeof x==='string' && Object.prototype.hasOwnProperty.call(items,x);
        if(typeof f.base==='boolean')return typeof x==='boolean';
        return typeof x==='number' && x%1===0 && x>=f.min && x<=f.max;
    }
function permissions(r){
        return {enabled:!!(r.f1&&r.f1.enabled),players:r.f1?r.f1.players.slice().sort():[]};
    }
    function changed(a){
        return a.original!==JSON.stringify(a.data)||a.accessOriginal!==JSON.stringify(a.access);
    }
    function accessTab(a,sheet){
        var r=state.room;
        function check(text,on,locked,change){
            var row=e('div',sheet,'ps-ruleline');
            var label=e('label',row,'ps-check');
            var input=e('input',label);
            input.type='checkbox';input.checked=on;input.disabled=locked||!a.edit||a.sending;
            label.appendChild(document.createTextNode(text));
            input.onchange=function(){change(input.checked);a.message='';draw(a);};
        }
        check(tr('Activer F1 pour cette partie','Enable F1 for this match'),a.access.enabled,false,function(on){
            a.access.enabled=on;a.access.players=on?[r.owner]:[];
        });
        e('div',sheet,'ps-rulehint',tr('Les joueurs cochés peuvent modifier les deux équipes. Les profils restent sur leur PC.','Selected players can edit both teams. Profiles stay on their PC.'));
        r.people.forEach(function(player){
            check(player.name+(player.id===r.owner?'  ·  '+tr('Hôte','Host'):''),a.access.players.indexOf(player.id)>=0,!a.access.enabled||player.id===r.owner,function(on){
                a.access.players=a.access.players.filter(function(id){return id!==player.id;});
                if(on)a.access.players.push(player.id);
                a.access.players.sort();
            });
        });
    }
    function problem(a){
        if(a.access.enabled&&!a.access.players.length)return tr('Sélectionne au moins un joueur','Select at least one player');
        var v=a.data,r=state.room,keys=Object.keys(v);
        if(a.original!==JSON.stringify(values(r)))
            return tr('Les règles ont changé. Rouvre le menu.','Settings changed. Reopen this menu.');
        for(var i=0;i<keys.length;i++){
            var f=fields[keys[i]];
            if(!valid(f,v[f.key],v))return label(f.label)+' · '+(f.min!==undefined?f.min+' – '+f.max:tr('Choix invalide','Invalid choice'));
        }
        if(v.shipBans&&available(v.shipBans)*v.shipLimit<(v.mode==='horde'?v.team1:Math.max(v.team1,v.team2+(r.extra?1:0))))
            return tr('Autorise davantage de vaisseaux','Select more ships');
        for(var t=0;t<2;t++){
            var n=r.bots[t].length+r.people.filter(function(h){return h.team===t;}).length;
            if(n>Math.min(v['team'+(t+1)],v.mode==='conquest3v3'?3:5))return tr('Trop de participants · équipe ','Too many participants · team ')+(t+1);
        }
        if(v.mode==='horde'&&(!r.pve||!r.fill||r.extra||r.bots[0].length||r.bots[1].length||v.team1!==5||v.team2!==5))
            return tr('Last Stand exige le PvE avec remplissage, 5 + 5 places, sans IA manuelle ni supplémentaire.','Last Stand requires PvE with fill, 5 + 5 slots and no manual or extra AI.');
        return '';
    }
    function leave(){active=null;render();}
    function gear(p,r,host){
        var changed=Object.keys(values(r)).filter(function(k){return r.rules[k]!==fields[k].base;});
        var b=btn(p,'',function(){
            closeLevels();
            active={access:permissions(r),accessOriginal:JSON.stringify(permissions(r)),members:JSON.stringify(r.people),id:r.id,owner:r.owner,edit:host&&!!(r.ruleKeys||[]).length,tab:0,data:values(r),original:JSON.stringify(values(r)),caps:JSON.stringify(r.ruleKeys)};
            render();
        },'ps-gear'+(changed.length?' ps-customized':''));
        b.title=title();b.setAttribute('aria-label',title());
        for(var i=0;i<4;i++){
            var tooth=e('i',b);
            tooth.style.webkitTransform=tooth.style.transform='rotate('+i*45+'deg)';
        }
        if(changed.length){
            var v=r.rules;
            e('div',p,'ps-brief',label(fields.mode.choices[v.mode])+(v.variant==='random'?'':' · '+v.variant)+'   /   '+changed.length+tr(' règle(s) modifiée(s)',' custom setting(s)'));
        }
    }
    function excluded(mask,i){return Math.floor(mask/Math.pow(2,i))%2===1;}
    function available(mask){
        return Object.keys(fields.shipBans.hulls).filter(function(id,i){return !excluded(mask,i);}).length;
    }
    function fleet(a){
        var f=fields.shipBans,ids=Object.keys(f.hulls).sort(),mask=a.data.shipBans;
        root.textContent='';
        var shade=e('div',root,'ps-shade'),panel=e('div',shade,'ps-screen ps-rulebox ps-fleet');
        var bar=e('div',panel,'ps-bar');
        e('div',bar,'ps-title',label(f.label));
        var count=e('div',bar,'ps-phase');
        var body=e('div',panel,'ps-hulls ship-selector-ships-wrapper');
        var foot=e('div',panel,'ps-footerules');
        var msg=e('div',foot,'ps-feedback');
        function back(){a.fleet=false;draw(a);}
        if(a.edit)btn(foot,tr('Tous les vaisseaux','All ships'),function(){a.data.shipBans=0;fleet(a);});
        btn(foot,tr('Retour','Back'),back,'ps-launch');
        var close=btn(bar,'',back,'ps-close');close.title=T('Fermer');
        function refreshFleet(){
            count.textContent=available(mask)+' / '+ids.length;
            msg.textContent=problem(a);
        }
        // Use the same ship entries and hangar images as the non-draft map selector.
        var byId={},types=['attack','healer','heavy','specialist','other'];
        if(window.DataStore&&typeof DataStore.query==='function'){
            try{DataStore.query({types:'ships',where:{superlock:false}}).forEach(function(ship){
                byId[String(ship.Id).replace(/-/g,'').toUpperCase()]=ship;
            });}catch(ignore){}
        }
        var rows=ids.map(function(id,i){
            var ship=byId[id],name=f.hulls[id];
            return {id:id,index:i,name:name,role:ship&&types.indexOf(ship.roleName)>=0?ship.roleName:'other',
                icon:ship&&ship.images&&ship.images.hangar||'images/ships/'+id+'/main.png'};
        });
        types.forEach(function(type){
            var group=rows.filter(function(r){return r.role===type;});
            if(!group.length)return;
            var grid=e('div',body,'ship-type-ships');
            group.sort(function(x,y){return x.name.localeCompare(y.name);}).forEach(function(r){
                var tile=btn(grid,r.name,function(){
                    if(!a.edit)return;
                    mask+=(excluded(mask,r.index)?-1:1)*Math.pow(2,r.index);
                    a.data.shipBans=mask;a.message='';paint();refreshFleet();
                },'ps-hull ship');
                tile.setAttribute('data-id',r.id);
                tile.setAttribute('aria-disabled',String(!a.edit));
                tile.textContent='';
                var art=e('span',tile,'image');
                art.style.backgroundImage='url("'+r.icon+'")';
                e('span',tile,'ps-hullname').textContent=r.name;
                function paint(){
                    var banned=excluded(mask,r.index);
                    tile.className='ps-hull ship'+(banned?' banned':'');
                    tile.setAttribute('aria-pressed',String(!banned));
                }
                paint();
            });
        });
        refreshFleet();
    }
function teamRow(a,p,f){
        var line=e('div',p,'ps-ruleline ps-pair'),title=e('div',line,'ps-key',label(f.label));
        line.setAttribute('data-rule',f.pair);
        if(f.key==='hullPct')e('div',title,'ps-unavailable',tr('Plafond de coque 10 000 000','Hull cap 10,000,000'));
        [f,fields[f.pair+'2']].forEach(function(field){
            var k=field.key,v=a.data,caption=tr('Équipe','Team')+' '+field.team;
            var col=e('div',line,'ps-team-col');
            col.setAttribute('data-side',k);
            if(!allowed(state.room,field)){e('span',col,'ps-unavailable',tr('Indisponible','Unavailable'));return;}
            var locked=a.sending||!a.edit;
            function update(value){v[k]=value;a.message='';refresh(a);}
            if(typeof field.base==='boolean'){
                var toggle=btn(col,caption,function(){update(!v[k]);paint();},'ps-fire');
                toggle.disabled=locked;toggle.setAttribute('role','checkbox');
                toggle.setAttribute('aria-label',label(f.label)+' '+caption);
                function paint(){toggle.setAttribute('aria-checked',String(v[k]));}
                paint();return;
            }
            e('div',col,'ps-team-name',caption);
            var cell=e('div',col,'ps-value');
            function step(n){
                input.value=Math.min(field.max,Math.max(field.min,(valid(field,v[k],v)?v[k]:field.base)+n));
                input.oninput();
            }
            btn(cell,'−',function(){step(-1);},'ps-step').disabled=locked;
            var input=e('input',cell);
            input.type='text';input.value=v[k];input.disabled=locked;
            input.setAttribute('aria-label',label(f.label)+' '+caption);
            input.oninput=function(){
                update(/^\d+$/.test(input.value)?Number(input.value):input.value);
                input.className=valid(field,v[k],v)?'':'ps-invalid';
            };
            btn(cell,'+',function(){step(1);},'ps-step').disabled=locked;
            e('span',cell,'ps-unit','%');
        });
    }

    function control(a,p,f){
        if(f.pair){if(f.team===1)teamRow(a,p,f);return;}
        var k=f.key,v=a.data,x=v[k],r=state.room;
        var row=e('div',p,'ps-ruleline'),name=e('div',row,'ps-key',label(f.label)),cell=e('div',row,'ps-value');
        row.setAttribute('data-rule',k);
        if(!allowed(r,f)&&!f.pending){
            e('span',cell,'ps-unavailable',f.pending?tr('À valider','Pending'):tr('Indisponible','Unavailable'));
            return;
        }
        if(f.hulls&&!a.sending){
            btn(cell,tr('Ouvrir','Open')+'   ·   '+available(x)+' / '+Object.keys(f.hulls).length,function(){a.fleet=true;fleet(a);},'ps-picker');
            return;
        }
        if(a.sending){e('span',cell,'',String(x));return;}
        if(f.pending){
            x=f.base;
            hint(tr('À valider','Pending'));
        }
        if(k==='hullPct')hint(tr('Plafond de coque 10 000 000','Hull cap: 10,000,000'));
        var locked=f.pending||!a.edit||a.sending||(f.requires&&!v[f.requires]);
        function hint(s){e('span',name,'ps-unavailable',s);}
        function update(value){v[k]=value;a.message='';refresh(a);}
        var list=choices(f,v);
        if(list){
            var keys=Object.keys(list);
            var pick=btn(cell,label(list[x]||x)+'   ▾',function(){
                var menu=e('div',cell,'ps-choice');
                keys.forEach(function(key){
                    btn(menu,label(list[key]),function(){
                        if(f.choices&&v.mode!==key&&k==='mode')v.variant='random';
                        update(key);draw(a);
                    },key===x?'ps-gold':'');
                });
                var selected=menu.querySelector('.ps-gold');
                if(selected)selected.focus();
                a.dropdown=menu;
            },'ps-picker');
            pick.disabled=locked||keys.length===1;
            if(f.variants&&keys.length===1)hint(tr('Carte unique','Single map'));
            if(f.variants&&v.mode==='vote')hint(tr('Appliquée si ce mode gagne le vote','Applies if that mode wins the vote'));
        }else if(typeof f.base==='boolean'){
            var box=e('label',cell,'ps-check'),toggle=e('input',box);
            toggle.type='checkbox';toggle.checked=x;toggle.disabled=locked;
            toggle.setAttribute('aria-label',label(f.label));
            box.appendChild(document.createTextNode(x?tr('Oui','On'):tr('Non','Off')));
            toggle.onchange=function(){update(toggle.checked);draw(a);};
        }else{
            if(!f.pending)hint((f.lab?tr('Expérimental · ','Experimental · '):'')+f.min+' – '+f.max);
            function step(delta){
                var old=valid(f,v[k],v)?v[k]:f.base;
                input.value=Math.max(f.min,Math.min(f.max,old+delta));input.oninput();
            }
            btn(cell,'−',function(){step(-1);},'ps-step').disabled=locked;
            var input=e('input',cell);
            input.type='text';input.value=x;input.disabled=locked;
            input.setAttribute('aria-label',label(f.label));
            input.oninput=function(){
                var n=/^\d+$/.test(input.value)?Number(input.value):input.value;
                update(n);input.className=valid(f,n,v)?'':'ps-invalid';
            };
            btn(cell,'+',function(){step(1);},'ps-step').disabled=locked;
            e('span',cell,'ps-unit',f.unit||'');
        }
    }
    function presets(a,p){
        var saved;
        try{
            saved=JSON.parse(window.localStorage.getItem(storeKey)||'[]');
            if(!Array.isArray(saved))throw Error();
        }catch(ignore){e('div',p,'ps-rulehint',tr('Stockage local indisponible','Local storage unavailable'));return;}
        function persist(){
            try{window.localStorage.setItem(storeKey,JSON.stringify(saved));draw(a);}
            catch(ignore){a.feedback.textContent=tr('Échec de la sauvegarde','Save failed');}
        }
        e('div',p,'ps-rulehint',tr('Profils sur cet appareil. Le serveur utilisera les règles du salon au lancement.','Presets stay on this device. The server uses the lobby rules at launch.'));
        var row=e('div',p,'ps-config'),name=e('input',row);
        name.type='text';name.maxLength=32;name.placeholder=tr('Nom du profil','Preset name');
        name.value=a.preset||'';
        name.oninput=function(){a.preset=name.value;};
        btn(row,tr('Enregistrer','Save'),function(){
            var n=name.value.trim(),index=-1;
            saved.forEach(function(o,i){if(o&&o.name===n)index=i;});
            if(!n||index<0&&saved.length>=20){a.message=tr('Nom requis · 20 profils max.','Name required · max 20 presets');refresh(a);return;}
            saved[index<0?saved.length:index]={name:n,data:a.data};
            a.preset=n;a.message=tr('Enregistré','Saved');persist();
        }).disabled=!!problem(a);
        saved.forEach(function(o,i){
            if(!o||typeof o.name!=='string')return;
            var item=e('div',p,'ps-config');
            var choose=btn(item,'',function(){
                var data=values(state.room,true);
                if(o.data){
                    ['hullPct','damagePct'].forEach(function(k){
                        if(o.data[k]!==undefined&&o.data[k+'2']===undefined&&fields[k+'2']&&allowed(state.room,fields[k+'2']))o.data[k+'2']=o.data[k];
                    });
                }
                var keys=o.data&&typeof o.data==='object'?Object.keys(o.data).filter(function(k){
                    return Object.prototype.hasOwnProperty.call(fields,k);
                }):[];
                if(!keys.length||keys.some(function(k){
                    return !Object.prototype.hasOwnProperty.call(data,k)||!valid(fields[k],o.data[k],o.data);
                })){a.message=tr('Profil incompatible avec ce serveur','Preset incompatible with this server');refresh(a);return;}
                keys.forEach(function(k){data[k]=o.data[k];});
                a.data=data;a.preset=o.name;a.message='';draw(a);
            },'ps-preset'+(o.name===a.preset?' ps-gold':''));
            choose.textContent=o.name;
            var remove=btn(item,tr('Supprimer','Delete'),function(){
                if(remove.getAttribute('data-confirm')){saved.splice(i,1);if(a.preset===o.name)a.preset=null;persist();}
                else{remove.setAttribute('data-confirm','1');remove.textContent=tr('Confirmer','Confirm');}
            },'ps-danger');
        });
    }
    function submit(a){
        if(!a.edit||a.sending||problem(a))return;
        if(!changed(a)){leave();return;}
        a.sending=true;draw(a);
        var update={rules:a.data};
            if(state.room.f1)update.f1=a.access;
            request('rules',update,function(){
            if(active!==a)return;
            var r=state.room;
            if(r&&r.id===a.id&&JSON.stringify(permissions(r))===JSON.stringify(a.access)&&JSON.stringify(values(r))===JSON.stringify(a.data)){
                active=null;
                return;
            }
            a.sending=false;
            a.message=tr('Règles non confirmées par le serveur','Settings not confirmed by the server');
            draw(a);
        });
    }
    function refresh(a){
        var err=problem(a);
        a.feedback.textContent=a.sending?tr('Envoi…','Sending…'):a.message||err||'';
        if(a.apply)a.apply.disabled=!!err||a.sending||!changed(a);
    }
    function draw(a){
        if(a.fleet){a.language=window.PSLang();fleet(a);return;}
        root.textContent='';a.dropdown=null;a.language=window.PSLang();
        var shade=e('div',root,'ps-shade'),box=e('div',shade,'ps-screen ps-rulebox');
        var bar=e('div',box,'ps-bar');
        e('div',bar,'ps-title',title());
        e('div',bar,'ps-phase',a.edit?tr('Hôte','Host'):tr('Consultation','View only'));
        var close=btn(bar,'',leave,'ps-close');close.title=T('Fermer');close.disabled=a.sending;
        var body=e('div',box,'ps-rulebody'),nav=e('div',body,'ps-nav'),sheet=e('div',body,'ps-sheet');
        var foot=e('div',box,'ps-footerules');
        a.feedback=e('div',foot,'ps-feedback');
        var tabs=groups.slice();
        if(state.room.f1)tabs.push({title:['Accès F1','F1 access'],access:true});
        if(a.edit)tabs.push({title:['Préréglages','Presets']});
        tabs.forEach(function(g,i){
            btn(nav,label(g.title),function(){a.tab=i;draw(a);},a.tab===i?'ps-current':'').disabled=a.sending;
        });
        var group=tabs[a.tab];
        e('div',sheet,'ps-topic',label(group.title));
        if(group.fields)group.fields.forEach(function(f){control(a,sheet,f);});
        else if(group.access)accessTab(a,sheet);
        else if(!a.sending)presets(a,sheet);
        if(!state.room.ruleKeys)e('div',sheet,'ps-rulehint',tr('Service de règles indisponible.','Match settings service unavailable.'));
        if(a.data.mode==='conquest3v3'&&a.tab===0)e('div',sheet,'ps-rulehint',tr('3v3 limite chaque équipe à trois places.','3v3 caps each team at three slots.'));
        if(a.edit)btn(foot,tr('Par défaut','Defaults'),function(){a.data=values(state.room,true);a.access={enabled:false,players:[]};a.message='';draw(a);}).disabled=a.sending;
        btn(foot,a.edit?tr('Annuler','Cancel'):T('Fermer'),leave,'ps-leave').disabled=a.sending;
        if(a.edit)a.apply=btn(foot,tr('Appliquer','Apply'),function(){submit(a);},'ps-launch');
        refresh(a);
    }
    function collapse(){
        if(!active||!active.dropdown)return false;
        var m=active.dropdown;m.parentNode.removeChild(m);active.dropdown=null;return true;
    }
    document.addEventListener('click',function(ev){
        if(active&&active.dropdown&&!active.dropdown.contains(ev.target))collapse();
    },true);
    return {gear:gear,travel:function(room){
        try{
            var key='PrivateSpace.nextDraft.v1';
            window.localStorage.removeItem(key);
            if(!room.rules||!room.rules.shipBans||room.phase==='match')return;
            var ids=Object.keys(fields.shipBans.hulls).sort().filter(function(id,i){return excluded(room.rules.shipBans,i);});
            window.localStorage.setItem(key,JSON.stringify({until:Date.now()+90000,ids:ids}));
        }catch(ignore){}
    },escape:function(){
        if(!active)return false;
        if(active.fleet){active.fleet=false;draw(active);return true;}
        if(!collapse()&&!active.sending)leave();
        return true;
    },reject:function(){
        if(active){active.sending=false;active.message=T(notice);draw(active);}
    },show:function(){
        var a=active,r=state&&state.room;
        if(!a)return false;
        if(!open||!r||r.id!==a.id||r.phase!=='lobby'||waking||failed||r.owner!==a.owner||JSON.stringify(r.ruleKeys)!==a.caps){active=null;return false;}
        if(a.members!==JSON.stringify(r.people)||a.accessOriginal!==JSON.stringify(permissions(r))){
            a.members=JSON.stringify(r.people);
            if(a.accessOriginal!==JSON.stringify(permissions(r))){
                a.access=permissions(r);a.accessOriginal=JSON.stringify(a.access);
            }
            a.access.players=a.access.players.filter(function(id){return r.people.some(function(p){return p.id===id;});});
            draw(a);
        }
        if(a.language!==window.PSLang())draw(a);
        if(!a.edit&&a.original!==JSON.stringify(values(r))){
            a.data=values(r);a.original=JSON.stringify(a.data);draw(a);
        }else if(!a.feedback)draw(a);
        else refresh(a);
        return true;
    }};
})(/*__RULE_CATALOG__*/);
