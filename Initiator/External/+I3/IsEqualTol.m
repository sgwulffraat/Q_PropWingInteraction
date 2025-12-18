function tf = IsEqualTol(a,b,varargin)
%ISEQUALTOL Equal values within a tolerance
% Compares values to be equal within a tolerance
%
% Syntax:
% tf = IsEqualTol(a,b)
% tf = IsEqualTol(a,b,tol)
% tf = IsEqualTol(a,b,method)
% tf = IsEqualTol(a,b,tol,method)
%
% tol: tolerance, defaults to 1e-6
% method: either 'element' or 'vector'
%   'element' compares element-wise, 'vector' compares the Frobenius norm
%
% See also: ismembertol

tol = 1e-6;
method = 'element';  % 'element' or 'vector'

for idx = 1:length(varargin)
    arg = varargin{idx};
    if isnumeric(arg)
        tol = arg;
    elseif ischar(arg) && any(strcmpi(arg, {'element','vector'}))
        method = arg;
    else
        Log.error('Unknown argument: %s', ToString(arg));
    end
end

if numel(a) == numel(b)
    if strcmpi(method,'vector')
        tf = norm(a(:) - b(:),'fro') < tol;
    else
        tf = all(abs(a(:) - b(:)) < tol);
    end
else
    tf = false;
end

end
