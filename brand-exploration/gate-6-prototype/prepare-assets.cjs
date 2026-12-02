const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto');
const root=__dirname, repo=path.resolve(root,'../../rekansiaga-web');
const {createRequire}=require('node:module');const req=createRequire(path.join(repo,'package.json'));
const React=req('react'),{renderToStaticMarkup}=req('react-dom/server'),icons=req('lucide-react');
const names=['ArrowRight','ArrowLeft','ArrowUpRight','Menu','X','Sun','Moon','Bell','Map','MapPin','Waves','Mountain','Flame','Wind','Building2','House','FileText','HandHeart','BookOpen','Activity','Search','ShieldCheck','ShieldAlert','Info','CircleAlert','CircleCheck','Clock3','RefreshCw','WifiOff','ChevronRight','ChevronLeft','Check','Upload','LockKeyhole','LogOut','Settings','Radio','Users','ClipboardList','History','Newspaper','Phone','Route','ExternalLink','Mail','Eye','Layers','LoaderCircle','ListFilter','Copy','TriangleAlert','CircleHelp','Signal','BatteryFull'];
let symbols='';for(const name of names){if(!icons[name])throw Error('Missing '+name);const svg=renderToStaticMarkup(React.createElement(icons[name]));symbols+=`<symbol id="${name}" viewBox="0 0 24 24">${svg.replace(/^<svg[^>]*>/,'').replace(/<\/svg>$/,'')}</symbol>\n`;}
fs.writeFileSync(path.join(root,'dist/assets/icons.svg'),`<svg xmlns="http://www.w3.org/2000/svg"><defs>${symbols}</defs></svg>`);
fs.writeFileSync(path.join(root,'dist/icons.js'),`window.REKAN_ICON_SYMBOLS=${JSON.stringify(symbols)};\n`);
fs.copyFileSync(path.join(repo,'node_modules/lucide-react/LICENSE'),path.join(root,'dist/assets/Lucide-LICENSE.txt'));
const master=path.resolve(root,'../../Logo-RekanSiaga/Logo RekanSiaga.png');
const hash=p=>crypto.createHash('sha256').update(fs.readFileSync(p)).digest('hex');
const copied=path.join(root,'dist/assets/logo-final.png');
if(hash(master)!==hash(copied))throw Error('Logo copy differs');
fs.writeFileSync(path.join(root,'evaluation/logo-integrity.json'),JSON.stringify({master,prototype:copied,sha256:hash(master),byteIdentical:true,transforms:'none; CSS object-fit:contain only'},null,2));
console.log('Prepared '+names.length+' existing Lucide icons; logo is byte-identical.');
