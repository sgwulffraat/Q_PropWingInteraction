""" Reads configuration data from mat file
Make sure the wing and propeller polars are stored in the right place
Settings are base settings"""
import numpy as np
import sys
import scipy.io
import numpy as np
from scipy import interpolate as si
import pandas as pd
import mat4py
import os
from Q_prop2 import WingSys



def load_config(matfile, viscous=False,skinfriction=True, iter_max=1, pg_correction=False):

    #matfile = 'ATR72.mat'
    dir = '../Data/'
    file = dir + matfile
    print('loading...' )
    data = mat4py.loadmat(file)  # input file which is used to create object
    print('loaded design')
    fc = data['data']['fc']
    wing = data['data']['wing']
    ib = data['data']['ib']
    wt = data['data']['wt']

    from BEM import BEM
    from Q.get_f import Get_f


    # --------------- Inboard Propeller ----------------
    class InboardPropeller:
        # Vinf = 30
        # J = 1.2
        if ib != []:
            B = ib['B']  # number of blades
            R = ib['R'] # propeller radius
            D = 2 * R  # propeller diameter
            pitch = ib['pitch']  # pitch angle
            rR_hub = ib['rR_hub']  # hub size [r/R]
            installation_angle = ib.get('installation_angle', 0)  # degrees
            alpha_prop = installation_angle  # angle of attack propeller
            RPM = ib['RPM']  # rotations per minute
            omega = 1*RPM/60 * (2*np.pi)#Vinf / (J * D) * 2 * np.pi  # rotational speed [rad/s]
            sign_rotation = -1  # 1 = outboard up, -1 = inboard up

            rR_beta = 0.7

            rR = np.array(ib['rR']) # blade section locations [r/R]
            #t = 1 / (max(rR) - min(rR)) * (rR - min(rR))  # distance to center from blade section [r/R]
            cR = np.array(ib['cR'])  # chord distribution
            theta =  np.array(ib['theta']) # twist distribution
            #theta += pitch  # blade twist

            theta0 = np.interp(rR_beta, rR, theta)
            theta = theta - theta0
            x = ib['x']    # spanwise position prop wrt LE [m]
            z = ib['z'] # vertical position prop
            y = ib['y']
            prop_ang = 0
            prop_angle_ = -np.deg2rad(prop_ang)
            prop_rot = np.array([[np.cos(prop_angle_), 0, np.sin(prop_angle_)],
                                 [0, 1, 0],
                                 [-np.sin(prop_angle_), 0, np.cos(prop_angle_)]])


            bem = BEM()
            bem.R = R
            bem.B = B
            bem.beta = pitch

            bem.theta_b = theta
            bem.cR_b = cR
            bem.rR_b = rR
            bem.rR_hub = rR_hub

            # If airfoil not known per section, polar of complete blade is used
            blade_name = ib['blade_name']
            if not ib['airfoils']:
                polar_mat_file = '../Data/Polars/Propeller/' + blade_name + '/PolarsData.mat'
                get_f = Get_f(polar_mat_file)
                get_f.analyse()
                bem.f_cl = get_f.f_cl
                bem.f_cd = get_f.f_cd
            else:
                bem.airfoil_folder = '../Data/Polars/Propeller/' + blade_name  # storage of airfoil polars

            urot = None
            loc = None

            grid_N = 10  # propeller split in number of panels (N x N)


    # --------------- WTM Propeller ----------------
    class WTMP:
        # Vinf = 30
        # J = 1.2
        if wt !=[]:
            B = wt['B']  # number of blades
            R = wt['R'] # propeller radius
            D = 2 * R  # propeller diameter
            pitch = wt['pitch']  # pitch angle
            rR_hub = wt['rR_hub'] # hub size [r/R]
            RPM = wt['RPM']
            omega = RPM/60 * 2 *np.pi #Vinf / (J * D) * 2 * np.pi  # rotational speed [rad/s]
            sign_rotation = -1  # 1 = outboard up, -1 = inboard up

            rR_beta = 0.7

            rR = np.array(wt['rR']) # blade section locations [r/R]
            # t = 1 / (max(rR) - min(rR)) * (rR - min(rR))  # distance to center from blade section [r/R]
            cR = np.array(wt['cR'])  # chord distribution
            theta = np.array(wt['theta'])  # twist distribution
            #theta += pitch  # blade twist

            theta0 = np.interp(rR_beta, rR, theta )
            theta = theta - theta0
            x = wt['x']  # spanwise position prop wrt LE [m]
            z = wt['z']  # vertical position prop
            y = wt['y']  # half spanwise position prop y/b/2

            prop_ang = wt.get('prop_ang', 0)
            alpha_prop = prop_ang + wing['alpha']
            prop_angle_ = -np.deg2rad(alpha_prop)
            prop_rot = np.array([[np.cos(prop_angle_), 0, np.sin(prop_angle_)],
                                 [0, 1, 0],
                                 [-np.sin(prop_angle_), 0, np.cos(prop_angle_)]])

            bem = BEM()
            bem.R = R
            bem.B = B
            bem.beta = pitch

            bem.theta_b = theta
            bem.cR_b = cR
            bem.rR_b = rR
            bem.rR_hub = rR_hub
            blade_name = wt['blade_name']
            if not wt['airfoils']:
                polar_mat_file = '../Data/Polars/Propeller/' + blade_name + 'PolarsData.mat'
                get_f = Get_f()
                get_f.analyse()
                bem.f_cl = get_f.f_cl
                bem.f_cd = get_f.f_cd
            else:
                bem.airfoil_folder = '../Data/Polars/Propeller/' + blade_name  # storage of airfoil polars

            urot = None
            loc = None
            grid_N = 20  # propeller split in number of panels (N x N)


    class Wing:
        c_r = wing['c_r']  # root chord
        c_t = wing['c_t']  # tip chord
        b = wing['b']    # span
        le_t = wing['le_t'] # value or false, x location of le tip

        alpha = wing['alpha']  # + wing['incidence']

        airfoil_dir = '../Data/Airfoil/Wing/'
        airfoil = wing['airfoil']
        polar_dir = '../Data/Polars/Wing/' + airfoil


        n = [8, 8, 8, 8, 8]  # chordwise panels per section
        m = [8, 29, 8, 30, 15]  # spanwise panels per section
        opt = ['nsin', 'uni', 'sin', 'nsin', 'uni']  # spacing type per section


    class FlightConditions:
        alt = fc['alt']  # altitude
        rho = fc['rho']  # density
        mu = fc['mu']  # viscosity
        #Tinf = 238.62
        a = fc['a']  # speed of sound
        M = fc['M']
        Vinf = fc['Vinf']


    class Options:
        settings = {'dJ': 0.8,                      # 0.5
                         'N_prop_map': 3,           # 3
                         'slipstream_length': 15.5,    # 2 # at least (c4 + x)*2
                         'dlbda': 0.1,              # 0.1
                         'dlb': 0.005,              # 0.005
                         'p_max': 10,               # 10
                         'lbda_max': 5,             # 5
                         'N_time_step': 30,         # 30
                         'N_slipstream_x': 70,      # 12 # 100 !!!!!!!!!!!!!!!!
                         'conway_s_max': 500,       # 500
                         'conway_ds': 0.1}          # 0.1
        turb = True
        visc = viscous
        skinf = skinfriction
        N_iter_max = iter_max
        pg_corr = pg_correction

    fc = FlightConditions()
    ib = InboardPropeller()
    wt = WTMP()
    wing = Wing()
    options = Options()

    return fc, ib, wt, wing, options


def main(matfile='ATR72.mat', alpha=0, viscous=False, skinf=True, iter_max=1, props=[], condition='pullup', pg_correction=False):

    fc, ib, wt, wing, options = load_config(matfile, viscous, skinf, iter_max, pg_correction)
    # wing.alpha = alpha

    # if condition=='pullup':
    #     fc.M = fc.M + 0.04
    #     fc.Vinf = fc.M*fc.a
    #     fc.alt = fc.alt + 3000 * 0.3048 # 3000ft to m
    #     print('2.G pullup load case')

    if 'ib' in props and 'wt' in props:
        propellers = [ib, wt]  # propellers to be taken into account
        wing.m = np.array([9, 29, 9, 30, 16]) #np.array([12, 33, 12, 22, 16])
        wing.n = np.array([1, 1, 1, 1, 1])#np.array([36, 36, 36, 36, 36])
        wing.opt = ['nsin', 'uni', 'sin', 'nsin', 'uni']
    elif 'wt' in props:
        propellers = [wt]
        wing.n = np.array([1,1])
        wing.m = np.array([22,7])
        wing.opt = ['uni', 'uni']
    elif 'ib' in props:
        propellers = [ib]
        wing.n = np.array([1,1,1,1])
        wing.m = np.array([10,11,10,15])
        wing.opt = ['nsin', 'uni', 'sin', 'nsin']
    elif props ==[]:
        wing.n = np.array([1])
        wing.m = np.array([25])
        wing.opt = ['uni']
        propellers = []

    wingsys = WingSys(fc, ib, wt, wing, options, propellers, plot=False)
    if propellers==[]:
         wingsys.run_vlm()
    else:
        wingsys.analyse()

    print('Done')
    print(wingsys.vlm.res)
    T = []
    for prop in wingsys.propellers:
        print(prop.bem.res_sum)
        t = prop.bem.res_sum['T']
        T.append(t)
    return wingsys, T


if __name__ == '__main__':
    import time

    def to_matlab_compatible(obj):
        import pandas as pd
        if isinstance(obj, (int, float, str, bool, np.ndarray)):
            return obj
        elif isinstance(obj, pd.DataFrame):
            return obj.to_dict('list')  # or 'series' if you want columns as Series
        elif isinstance(obj, pd.Series):
            return obj.tolist()
        elif isinstance(obj, list):
            return [to_matlab_compatible(item) for item in obj]
        elif isinstance(obj, dict):
            return {k: to_matlab_compatible(v) for k, v in obj.items()}
        elif hasattr(obj, '__dict__'):
            return {k: to_matlab_compatible(v) for k, v in obj.__dict__.items()
                    if not k.startswith('_') and not callable(v)}
        else:
            return str(obj)  # fallback: convert to string

    def save_data(wingsys, name, save_dir):
        if not os.path.exists(save_dir):
            raise Exception(f'Save directory {save_dir} does not exist. Please create it before running the script.')
        # Collect unique set of all second elements from P1 and P2 arrays, sorted
        panels = to_matlab_compatible(wingsys.vlm.Panels)
        y_set = set()
        for panel in panels:
            y_set.add(panel['P1'][1])
            y_set.add(panel['P2'][1])
            y_set.add(panel['P3'][1])
            y_set.add(panel['P4'][1])
        y_sorted = sorted(y_set)
        wingsys_data = {
            'b': wingsys.le[-1][1]*2,
            'y_': y_sorted,
            'y': [panel['CP'][1] for panel in panels],
            'res': to_matlab_compatible(wingsys.vlm.res),
            'vlm': to_matlab_compatible(wingsys.vlm),
            'Strip': wingsys.vlm.Strip.to_dict('list'),
            'y_strip': wingsys.vlm.Strip.index.to_list(),
            'prop_res': [prop.bem.res.to_dict('list') for prop in wingsys.propellers],
            'prop_res_sum': [prop.bem.res_sum for prop in wingsys.propellers],
            'prop_data': to_matlab_compatible(wingsys.propellers),
            'run_time': elapsed_time,
        }
        scipy.io.savemat(save_dir + name, wingsys_data)
        print(f'Saved wingsys data to {save_dir}{name}')
    
    # res = main('Temp/Temp_design.mat', 3, viscous=False, skinf=False, props=['ib', 'wt'], iter_max=1)
    # wingsys, T = main('/Design/Modified/TP_tip_high_02_kink0_ATRairfoil/original/TP_tip_high_02_kink0_ATRairfoil_corrected.mat', 2.68526, viscous=False, skinf=False, props=['ib', 'wt'], iter_max=15)
    save_dir = '../../propwingaircraftinteraction/APS/Verification/Results/TP_tip_high_02_kink0_ATRairfoil/'
    run_dir = '/Design/Validation/TP_tip_high_02_kink0_ATRairfoil_cruise_data.mat'
    alpha = 2.68526
    # # Run clean wing analysis no pg
    # start_time = time.time()
    # wingsys_clean, T = main(run_dir, 3.25, viscous=False, skinf=False, props=[], iter_max=15, pg_correction=False)
    # elapsed_time = time.time() - start_time
    # minutes = int(elapsed_time // 60)
    # seconds = elapsed_time % 60
    # print('\n--- Clean Wing Results ---')
    # print(f"Execution time: {minutes} minutes, {seconds:.2f} seconds\n")
    # save_data(wingsys_clean, 'qvl_res_clean_no_pg_rot.mat', save_dir)
    
    # Run main analysis no pg
    start_time = time.time()
    wingsys, T = main(run_dir, alpha, viscous=False, skinf=False, props=['ib', 'wt'], iter_max=15, pg_correction=False)
    elapsed_time = time.time() - start_time
    minutes = int(elapsed_time // 60)
    seconds = elapsed_time % 60
    print('\n--- Final Results ---')
    print(f"Execution time: {minutes} minutes, {seconds:.2f} seconds\n")
    save_data(wingsys, 'qvl_res_no_pg_weiss.mat', save_dir)

    # # # Run clean wing analysis with pg
    # start_time = time.time()
    # wingsys_clean, T = main(run_dir, alpha, viscous=False, skinf=False, props=[], iter_max=15, pg_correction=True)
    # elapsed_time = time.time() - start_time
    # minutes = int(elapsed_time // 60)
    # seconds = elapsed_time % 60
    # print('\n--- Clean Wing Results ---')
    # print(f"Execution time: {minutes} minutes, {seconds:.2f} seconds\n")
    # save_data(wingsys_clean, 'qvl_res_clean_pg_rot.mat', save_dir)
    
    # Run main analysis with pg
    start_time = time.time()
    wingsys, T = main(run_dir, alpha, viscous=False, skinf=False, props=['ib', 'wt'], iter_max=15, pg_correction=True)
    elapsed_time = time.time() - start_time
    minutes = int(elapsed_time // 60)
    seconds = elapsed_time % 60
    print('\n--- Final Results ---')
    print(f"Execution time: {minutes} minutes, {seconds:.2f} seconds\n")
    save_data(wingsys, 'qvl_res_pg_weiss.mat', save_dir)

