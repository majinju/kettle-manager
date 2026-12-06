
/*UserLogin*/
export default class UserLogin {
    sys!: Sys;
    user!: User;
    dateType!: string;
    msg!: string;
    status!: boolean;
}

export interface Sys {
    clientIp: string;
    zxyhs: number;
    token: string;
}

export interface User {
    dxqxys: Object;
    id: string;
    jgxx: Object;
    jsMap: Object;
    lxdh: Object;
    qxMap: Object;
    sfzh: string;
    ssjg: string;
    tails: Object;
    thlx: string;
    tx: string;
    yhdm: string;
    yhxm: string;
}
