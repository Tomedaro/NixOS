.pragma library

var owner = null;

function claim(tip) {
    if (owner && owner !== tip)
        owner.dismiss();
    owner = tip;
}

function release(tip) {
    if (owner === tip)
        owner = null;
}
