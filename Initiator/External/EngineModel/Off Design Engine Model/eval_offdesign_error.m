function [OFFPOINTDATA, error] = eval_offdesign_error(choice, FCONDATA, MODELDATA, POINTDATA, CONTROLDATA, LIMITERSDATA)

switch choice
    case 'ZT4'
        [OFFPOINTDATA, error] = OFFD_performance_model(FCONDATA, MODELDATA, POINTDATA, CONTROLDATA);
    case 'ZXNH'
        [OFFPOINTDATA, error] = OFFD_performance_model(FCONDATA, MODELDATA, POINTDATA, CONTROLDATA);
    case 'limiter'
        [OFFPOINTDATA, error] = OFFD_performance_model(FCONDATA, MODELDATA, POINTDATA, CONTROLDATA, LIMITERSDATA);
end
end

