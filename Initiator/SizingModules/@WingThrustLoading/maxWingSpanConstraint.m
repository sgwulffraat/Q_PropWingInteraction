function [WingLoading, varargout] = maxWingSpanConstraint(obj)
% Calculated the minimum WingLoading on the Wing Span limit.
% WingLoading is based on the max WingSpan (specified or based on airport
% classifications), MTOM and specified Aspect Ratio

MaxWingSpan = obj.Requirements.MaxWingSpan;
MaxWingSurface = MaxWingSpan^2 / obj.InputData.WingAspectRatio;

WingLoading = obj.WeightResults.HarmonicMission.MTOM * obj.InputData.TakeOffATM.Gravity / MaxWingSurface;

if nargout == 2
    varargout{1} = ['b_{max} = ' num2str(MaxWingSpan) ' m'];
end

end