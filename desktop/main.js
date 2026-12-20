const { app, BrowserWindow, Menu, shell } = require('electron');
const path = require('path');

const isDev = !app.isPackaged;

function createWindow(){
  const win = new BrowserWindow({
    width: 1180,
    height: 860,
    minWidth: 940,
    minHeight: 620,
    title: 'پلتفرم معامله',
    backgroundColor: '#0E1619',
    autoHideMenuBar: true,
    webPreferences: {
      contextIsolation: true,
      nodeIntegration: false,
      // تا درخواست مستقیم به API بروکرها (OKX، OANDA و بروکرهای دستی) از داخل برنامه بدون محدودیت CORS انجام شود
      webSecurity: false
    }
  });

  win.loadFile(path.join(__dirname, 'trade.html'));

  // لینک‌های بیرونی و mailto در برنامهٔ پیش‌فرض ویندوز باز شوند
  win.webContents.setWindowOpenHandler(({ url }) => {
    if(/^(https?:|mailto:)/i.test(url)){
      shell.openExternal(url);
      return { action: 'deny' };
    }
    return { action: 'allow' };
  });
  win.webContents.on('will-navigate', (e, url) => {
    if(/^(https?:|mailto:)/i.test(url)){
      e.preventDefault();
      shell.openExternal(url);
    }
  });

  if(isDev) win.webContents.openDevTools({ mode: 'detach' });
  return win;
}

function buildMenu(){
  const template = [
    {
      label: 'برنامه',
      submenu: [
        { label: 'بارگذاری مجدد', accelerator: 'CmdOrCtrl+R', click: (_item, win) => { if(win) win.reload(); } },
        { type: 'separator' },
        { label: 'خروج', accelerator: 'CmdOrCtrl+Q', click: () => app.quit() }
      ]
    },
    {
      label: 'صفحه‌ها',
      submenu: [
        { label: 'پلتفرم معامله', click: (_item, win) => { if(win) win.loadFile(path.join(__dirname, 'trade.html')); } },
        { label: 'اسکنر بازار', click: (_item, win) => { if(win) win.loadFile(path.join(__dirname, 'market.html')); } }
      ]
    }
  ];
  Menu.setApplicationMenu(Menu.buildFromTemplate(template));
}

const gotLock = app.requestSingleInstanceLock();
if(!gotLock){
  app.quit();
} else {
  app.on('second-instance', () => {
    const win = BrowserWindow.getAllWindows()[0];
    if(win){
      if(win.isMinimized()) win.restore();
      win.focus();
    }
  });

  app.whenReady().then(() => {
    buildMenu();
    createWindow();
    app.on('activate', () => {
      if(BrowserWindow.getAllWindows().length === 0) createWindow();
    });
  });

  app.on('window-all-closed', () => {
    if(process.platform !== 'darwin') app.quit();
  });
}
