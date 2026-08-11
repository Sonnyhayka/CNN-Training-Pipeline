import numpy as np
from tensorflow import keras

NUM_FILTERS = 8
WINDOW = 5
NUM_CLASSES = 10
EPOCHS = 5
BATCH_SIZE = 128


def build_model():
    model = keras.Sequential(
        [
            keras.layers.Input(shape=(28, 28, 1)),
            keras.layers.Conv2D(
                NUM_FILTERS, WINDOW, padding="same", use_bias=False, activation="relu"
            ),
            keras.layers.MaxPooling2D(2),
            keras.layers.Flatten(),
            keras.layers.Dense(NUM_CLASSES),
        ]
    )
    model.compile(
        optimizer="adam",
        loss=keras.losses.SparseCategoricalCrossentropy(from_logits=True),
        metrics=["accuracy"],
    )
    return model


def main():
    (x_train, y_train), (x_test, y_test) = keras.datasets.mnist.load_data()
    x_train = x_train.astype(np.float32) / 255.0
    x_test = x_test.astype(np.float32) / 255.0
    model = build_model()
    model.summary()
    model.fit(
        x_train,
        y_train,
        epochs=EPOCHS,
        batch_size=BATCH_SIZE,
        validation_split=0.1,
        verbose=2,
    )
    _, acc = model.evaluate(x_test, y_test, verbose=0)
    print(f"float test accuracy: {acc:.4f}")
    model.save("python/model.keras")
    print("saved python/model.keras")


if __name__ == "__main__":
    main()
