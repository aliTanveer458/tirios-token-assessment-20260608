pragma solidity 0.7.0;

import "./IERC20.sol";
import "./IMintableToken.sol";
import "./IDividends.sol";
import "./SafeMath.sol";

contract Token is IERC20, IMintableToken, IDividends {
  // ------------------------------------------ //
  // ----- BEGIN: DO NOT EDIT THIS SECTION ---- //
  // ------------------------------------------ //
  using SafeMath for uint256;
  uint256 public totalSupply;
  uint256 public decimals = 18;
  string public name = "Test token";
  string public symbol = "TEST";
  mapping (address => uint256) public balanceOf;
  // ------------------------------------------ //
  // ----- END: DO NOT EDIT THIS SECTION ------ //
  // ------------------------------------------ //

  mapping(address => mapping(address => uint256)) private _allowances;

  address[] private _holders;
  mapping(address => uint256) private _holderIndexPlusOne;

  mapping(address => uint256) private _withdrawableDividends;

  // IERC20

  function allowance(address owner, address spender) external view override returns (uint256) {
    return _allowances[owner][spender];
  }

  function transfer(address to, uint256 value) external override returns (bool) {
    _transfer(msg.sender, to, value);
    return true;
  }

  function approve(address spender, uint256 value) external override returns (bool) {
    _allowances[msg.sender][spender] = value;
    return true;
  }

  function transferFrom(address from, address to, uint256 value) external override returns (bool) {
    uint256 allowed = _allowances[from][msg.sender];
    require(allowed >= value);

    _allowances[from][msg.sender] = allowed.sub(value);
    _transfer(from, to, value);
    return true;
  }

  // IMintableToken

  function mint() external payable override {
    require(msg.value > 0);

    balanceOf[msg.sender] = balanceOf[msg.sender].add(msg.value);
    totalSupply = totalSupply.add(msg.value);
    _syncHolder(msg.sender);
  }

  function burn(address payable dest) external override {
    uint256 amount = balanceOf[msg.sender];

    balanceOf[msg.sender] = 0;
    totalSupply = totalSupply.sub(amount);
    _syncHolder(msg.sender);

    dest.transfer(amount);
  }

  // IDividends

  function getNumTokenHolders() external view override returns (uint256) {
    return _holders.length;
  }

  function getTokenHolder(uint256 index) external view override returns (address) {
    if (index == 0 || index > _holders.length) {
      return address(0);
    }

    return _holders[index - 1];
  }

  function recordDividend() external payable override {
    require(msg.value > 0);
    require(totalSupply > 0);

    for (uint256 i = 0; i < _holders.length; i++) {
      address holder = _holders[i];
      uint256 payout = msg.value.mul(balanceOf[holder]).div(totalSupply);
      _withdrawableDividends[holder] = _withdrawableDividends[holder].add(payout);
    }
  }

  function getWithdrawableDividend(address payee) external view override returns (uint256) {
    return _withdrawableDividends[payee];
  }

  function withdrawDividend(address payable dest) external override {
    uint256 amount = _withdrawableDividends[msg.sender];
    _withdrawableDividends[msg.sender] = 0;

    dest.transfer(amount);
  }

  function _transfer(address from, address to, uint256 value) private {
    require(balanceOf[from] >= value);

    balanceOf[from] = balanceOf[from].sub(value);
    balanceOf[to] = balanceOf[to].add(value);

    _syncHolder(from);
    _syncHolder(to);
  }

  function _syncHolder(address holder) private {
    uint256 idxPlusOne = _holderIndexPlusOne[holder];

    if (balanceOf[holder] > 0) {
      if (idxPlusOne == 0) {
        _holders.push(holder);
        _holderIndexPlusOne[holder] = _holders.length;
      }
      return;
    }

    if (idxPlusOne == 0) {
      return;
    }

    uint256 idx = idxPlusOne - 1;
    uint256 lastIdx = _holders.length - 1;

    if (idx != lastIdx) {
      address lastHolder = _holders[lastIdx];
      _holders[idx] = lastHolder;
      _holderIndexPlusOne[lastHolder] = idx + 1;
    }

    _holders.pop();
    _holderIndexPlusOne[holder] = 0;
  }
}