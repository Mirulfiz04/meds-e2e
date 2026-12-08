// Page objects: every selector the flows use, one object per screen.
// Loaded with `- runScript: ../elements/pages.js`; used as ${output.page.<screen>.<name>}.
// Selectors are regular expressions matched against the whole label, so '?' is escaped.
output.page = {
  login: {
    // Hint text only: gone once the field has a value (switch to ids when the app adds them).
    email: 'Email',
    password: 'Password',
    submit: 'Login',
    createAccount: 'Create New Account',
    errorEmail: 'Enter a valid email',
    errorPassword: 'Enter your password',
  },
  register: {
    submit: 'Create Account',
    errorName: 'Enter your name',
    errorEmail: 'Enter a valid email',
    errorPassword: 'At least 6 characters',
    errorConfirm: 'Confirm your password',
  },
  nav: {
    home: 'Home',
    history: 'History',
    insights: 'Insights',
    profile: 'Profile',
  },
  home: {
    startSession: 'Start New Session',
    // Home merges its status card into one label.
    status: 'Current Status.*',
  },
  readiness: {
    title: 'Session options.*',
    heartRateSwitchId: 'heart_sensor_switch',
    startId: 'session_start',
    startAnyway: 'Start anyway',
    seated: 'I am seated and ready.*',
    face: 'My face is clearly visible.*',
    disclaimer: 'I understand that this system is for wellness.*',
  },
  live: {
    title: 'Live Session.*', // merged with the notification badge
    cameraOnly: '.*Camera-only mode.*',
    timerRunning: '.*00:(0[1-9]|[1-5][0-9]).*', // the session clock has left 00:00 (MEDS #8)
    stop: 'Stop Session',
    endTitle: 'End Monitoring Session\\?',
    endConfirm: 'End Session',
  },
  history: {
    content: 'Search session or date|No monitoring sessions found',
    empty: 'No monitoring sessions found.*',
    search: 'Search session or date.*',
    card: '.*View Summary.*',
  },
  insights: {
    subtitle: 'Understand your emotions & wellness better.',
  },
  profile: {
    privacy: 'Privacy & Security.*', // the card label repeats the title (MEDS #99)
    firstItem: 'Personal Information.*', // guess: the card's label may carry extra text; verify with a hierarchy dump
    logout: 'Log Out',
    logoutTitle: 'Log out\\?',
    logoutQuestion: 'Are you sure you want to log out\\?',
  },
  privacy: {
    deleteHistory: 'Delete session history',
    deleteTitle: 'Delete session history\\?',
    deleteConfirm: 'Delete',
  },
};
